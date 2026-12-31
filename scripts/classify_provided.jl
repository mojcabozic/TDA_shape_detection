# Names the shapes of all saved clouds: the five provided ones and the five generated ones.
# Run with:  julia --project=. scripts/classify_provided.jl

using TDA_shape_detection

project_folder = dirname(@__DIR__)

for file in ("examples.jld2", "geometric_pointclouds.jld2")
    println("\n", file)
    clouds = load_clouds(joinpath(project_folder, file))
    for name in sort(collect(keys(clouds)))
        println("  ", rpad(name, 18), classify(clouds[name]))
    end
end
