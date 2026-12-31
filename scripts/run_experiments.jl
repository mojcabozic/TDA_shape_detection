# Measures how often the classifier is right under different disturbances.
# Every answer is written as one row of results/experiments.csv.
#
# Run with:  julia --project=. --threads=auto scripts/run_experiments.jl 10
# The number at the end says how many clouds are made per shape and setting.

using TDA_shape_detection
using Random

repeats = isempty(ARGS) ? 2 : parse(Int, ARGS[1])
results_folder = joinpath(dirname(@__DIR__), "results")
mkpath(results_folder)

# Each experiment changes one thing and keeps everything else normal.
experiments = [
    (name = "rotation",    values = [0],                                 shapes = MAIN_SHAPES),
    (name = "extra_shape", values = [0],                                 shapes = EXTRA_SHAPES),
    (name = "noise",       values = [0.01, 0.02, 0.03, 0.04, 0.05, 0.06, 0.08, 0.10],
                                                                         shapes = MAIN_SHAPES),
    (name = "outliers",    values = [0.002, 0.01, 0.05],                 shapes = MAIN_SHAPES),
    (name = "cloud_size",  values = [300, 600, 1200],                    shapes = MAIN_SHAPES),
    (name = "landmarks",   values = [100, 200, 300, 600],                shapes = MAIN_SHAPES),
]

"Make a cloud for one experiment. Every cloud is also rotated and moved."
function make_test_cloud(experiment, value, shape)
    cloud = experiment == "cloud_size" ? make_shape(shape, value) : make_shape(shape)
    if experiment == "noise"
        cloud = add_noise(cloud, value)
    elseif experiment == "outliers"
        cloud = add_outliers(cloud, value)
    end
    shift = 10 * randn(size(cloud, 2))
    return translate(rotate_randomly(cloud), shift)
end

# One job is one cloud. The seed makes every job repeatable.
jobs = []
for experiment in experiments, value in experiment.values, shape in experiment.shapes
    for repeat in 1:repeats
        push!(jobs, (; experiment = experiment.name, value, shape, seed = length(jobs) + 1))
    end
end

println("Building references for the silhouette method ...")
Random.seed!(1_000_000)
references = build_references(MAIN_SHAPES)

println("Running $(length(jobs)) clouds on $(Threads.nthreads()) threads ...")
output = open(joinpath(results_folder, "experiments.csv"), "w")
println(output, "experiment,value,shape,method,expected,answer,seconds")
output_lock = ReentrantLock()          # only one thread may write at a time

function write_row(job, method, answer, seconds)
    row = (job.experiment, job.value, job.shape, method,
           expected_answer(job.shape), answer, round(seconds, digits = 3))
    lock(output_lock) do
        println(output, join(row, ","))
        flush(output)                  # saved immediately, so a crash loses nothing
    end
end

Threads.@threads for job in jobs
    Random.seed!(job.seed)
    cloud = make_test_cloud(job.experiment, job.value, job.shape)

    look = job.experiment == "landmarks" ? Look(job.value, NORMAL_LOOK.cap) : NORMAL_LOOK
    seconds = @elapsed answer = classify(cloud; look)
    write_row(job, "tree", answer.name, seconds)

    if job.experiment in ("rotation", "noise")
        seconds = @elapsed name = classify_by_silhouette(cloud, references)
        write_row(job, "silhouette", name, seconds)
    end
end

close(output)
println("Saved results/experiments.csv")
