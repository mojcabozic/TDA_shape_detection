# Draws all figures for the report into the folder results/.
# Run with:  julia --project=. scripts/make_figures.jl
# The last two figures need results/experiments.csv, made by run_experiments.jl.

using TDA_shape_detection
using GLMakie
using Random

const RESULTS = joinpath(dirname(@__DIR__), "results")

# --- Pictures of clouds and diagrams --------------------------------------------

"Draw a cloud in 3D. A 4th coordinate is shown as colour."
function draw_cloud!(position, cloud, title)
    axis = Axis3(position; title, aspect = :data)
    hidedecorations!(axis)
    color = size(cloud, 2) == 4 ? cloud[:, 4] : :dodgerblue
    scatter!(axis, cloud[:, 1], cloud[:, 2], cloud[:, 3]; color, markersize = 4)
end

"Draw births and deaths. Points far above the diagonal are the real holes."
function draw_diagram!(position, cloud, title)
    holes = hole_lifetimes(landmarks(clean(cloud), NORMAL_LOOK.landmark_count))
    axis = Axis(position; title, xlabel = "birth", ylabel = "death",
                aspect = 1, limits = (0, 1.05, 0, 1.05))
    lines!(axis, [0, 1], [0, 1]; color = :gray)
    scatter!(axis, Point2f.(holes.loops); color = :darkorange, label = "loops")
    scatter!(axis, Point2f.(holes.cavities); color = :purple, marker = :rect,
             label = "cavities")
    return axis
end

"One column per shape: the cloud above, its persistence diagram below."
function save_clouds_with_diagrams(shapes, filename)
    figure = Figure(size = (320 * length(shapes), 660))
    for (column, shape) in enumerate(shapes)
        cloud = make_shape(shape)
        draw_cloud!(figure[1, column], cloud, string(shape))
        axis = draw_diagram!(figure[2, column], cloud, "")
        column == 1 && axislegend(axis; position = :rb)
    end
    save(joinpath(RESULTS, filename), figure)
    println("Saved results/", filename)
end

# --- Results of the experiments -------------------------------------------------

"Read the CSV file into a list of named tuples, one per row."
function read_results()
    rows = []
    for line in readlines(joinpath(RESULTS, "experiments.csv"))[2:end]
        experiment, value, shape, method, expected, answer, seconds = split(line, ",")
        push!(rows, (; experiment, value = parse(Float64, value), shape, method,
                       expected, answer, seconds = parse(Float64, seconds)))
    end
    return rows
end

"Percentage of rows with the correct answer."
percent_correct(rows) = 100 * count(row -> row.answer == row.expected, rows) / length(rows)

"Line chart: correct answers against the noise level, for both methods."
function save_noise_chart(results)
    figure = Figure(size = (700, 420))
    axis = Axis(figure[1, 1]; xlabel = "noise (% of RMS radius)",
                ylabel = "correct answers (%)", limits = (nothing, nothing, 0, 105))

    for (method, color) in (("tree", :dodgerblue), ("silhouette", :darkorange))
        # The rotation experiment is the same test with noise 0.
        rows = filter(results) do row
            row.method == method && row.experiment in ("rotation", "noise")
        end
        levels = sort(unique(row.value for row in rows))
        correct = [percent_correct(filter(row -> row.value == level, rows)) for level in levels]
        scatterlines!(axis, 100 * levels, correct; color, label = method)
    end
    axislegend(axis; position = :lb)
    save(joinpath(RESULTS, "accuracy_noise.png"), figure)
    println("Saved results/accuracy_noise.png")
end

"Table of true shape against given answer. Darker means more often."
function save_confusion_matrix(results, noise_level)
    rows = filter(results) do row
        row.method == "tree" && row.experiment == "noise" && row.value == noise_level
    end
    shapes = string.(MAIN_SHAPES)
    answers = sort(unique(vcat([row.expected for row in rows], [row.answer for row in rows])))
    counts = [count(row -> row.shape == shape && row.answer == answer, rows)
              for answer in answers, shape in shapes]

    figure = Figure(size = (760, 560))
    axis = Axis(figure[1, 1]; xlabel = "answer", ylabel = "true shape",
                title = "Decision tree at $(round(Int, 100 * noise_level)) % noise",
                xticks = (1:length(answers), answers), xticklabelrotation = π / 4,
                yticks = (1:length(shapes), shapes), yreversed = true)
    heatmap!(axis, 1:length(answers), 1:length(shapes), counts; colormap = :Blues)
    for i in eachindex(answers), j in eachindex(shapes)
        counts[i, j] > 0 && text!(axis, i, j; text = string(counts[i, j]),
                                  align = (:center, :center),
                                  color = counts[i, j] > maximum(counts) / 2 ? :white : :black)
    end
    filename = "confusion_noise_$(round(Int, 100 * noise_level)).png"
    save(joinpath(RESULTS, filename), figure)
    println("Saved results/", filename)
end

# --- Draw everything ------------------------------------------------------------

mkpath(RESULTS)
Random.seed!(1)
save_clouds_with_diagrams(MAIN_SHAPES[1:5], "shapes_1.png")
save_clouds_with_diagrams(MAIN_SHAPES[6:10], "shapes_2.png")

if isfile(joinpath(RESULTS, "experiments.csv"))
    results = read_results()
    save_noise_chart(results)
    save_confusion_matrix(results, 0.06)
else
    println("No results/experiments.csv yet, so the result charts were skipped.")
end
