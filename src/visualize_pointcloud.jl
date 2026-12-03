using GLMakie
using JLD2

function visualize_cloud(cloud; name="Point cloud",
                         filename="pointcloud.png")

    n = length(cloud)
    d = length(first(cloud))

    X = reduce(vcat, [permutedims(collect(p)) for p in cloud])

    fig = Figure(size=(1200, 900))

    ax = Axis3(
        fig[1,1],
        title=name,
        xlabel="X",
        ylabel="Y",
        zlabel="Z",
        aspect=:data
    )

    if d == 3
        scatter!(ax, X[:,1], X[:,2], X[:,3],
                 markersize=5)

    elseif d == 4
        points = scatter!(
            ax,
            X[:,1], X[:,2], X[:,3],
            color=X[:,4],
            colormap=:viridis,
            markersize=5
        )

        Colorbar(fig[1,2], points, label="Coordinate 4")
    end

    save(filename, fig)

    println("Saved visualization to: ", abspath(filename))

    return fig
end


data = load("examples.jld2")

for i in 1:5
    cloud = data["cloud$i"]

    visualize_cloud(
        cloud,
        name="Point Cloud $i",
        filename="cloud$i.png"
    )
end