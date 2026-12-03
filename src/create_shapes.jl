using JLD2
using Random
using GLMakie

Random.seed!(42)

N = 2500

# Random directions on the unit sphere
function sphere_directions(n)
    X = randn(n, 3)
    X ./= sqrt.(sum(X.^2, dims=2))
    return X
end

# 1. Long, thin line segment (3D)
function line_segment(n)
    return [
        (4rand()-2, 0.025randn(), 0.025randn())
        for _ in 1:n
    ]
end

# 2. Flat circular disk (3D)
function flat_disc(n)
    [
        (r*cos(θ), r*sin(θ), 0.015randn())
        for (r, θ) in
        ((sqrt(rand()), 2π*rand()) for _ in 1:n)
    ]
end

# 3. Perturbed 3-disc (potato-like solid)
function perturbed_3disc(n)
    directions = sphere_directions(n)

    [
        begin
            x, y, z = directions[i,:]

            θ = atan(y, x)

            R = 1.0 +
                0.18*sin(3θ)*sqrt(x^2+y^2) +
                0.12*cos(4θ)*z

            r = R*cbrt(rand())

            (r*x, r*y, r*z)
        end
        for i in 1:n
    ]
end

# 4. Ellipsoid surface
function ellipsoid(n)
    directions = sphere_directions(n)

    [
        (2.0*p[1], 0.9*p[2], 0.5*p[3])
        for p in eachrow(directions)
    ]
end

# 5. Circle (3D planar ring)
function circle(n)
    [
        (cos(θ), sin(θ), 0.0)
        for θ in range(0, 2π, length=n+1)[1:end-1]
    ]
end

# Generate datasets
clouds = Dict(
    "line_segment" => line_segment(N),
    "flat_disc" => flat_disc(N),
    "perturbed_3disc" => perturbed_3disc(N),
    "ellipsoid" => ellipsoid(N),
    "circle" => circle(N)
)

# Save everything
jldsave(
    "geometric_pointclouds.jld2";
    line_segment = clouds["line_segment"],
    flat_disc = clouds["flat_disc"],
    perturbed_3disc = clouds["perturbed_3disc"],
    ellipsoid = clouds["ellipsoid"],
    circle = clouds["circle"]
)

println("Geometric datasets saved!")


function visualize_cloud(cloud; name="Point cloud",
                         filename="pointcloud.png")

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
        scatter!(
            ax,
            X[:,1], X[:,2], X[:,3],
            markersize=5,
            color=:dodgerblue
        )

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

    println("Saved: ", abspath(filename))

    return fig
end


# Load geometric point clouds
data = load("geometric_pointclouds.jld2")

# Dataset names and output filenames
datasets = [
    ("line_segment", "line_segment.png"),
    ("flat_disc", "flat_disc.png"),
    ("perturbed_3disc", "perturbed_3disc.png"),
    ("ellipsoid", "ellipsoid.png"),
    ("circle", "circle.png")
]

# Visualize and save all datasets
for (name, filename) in datasets

    cloud = data[name]

    visualize_cloud(
        cloud,
        name=name,
        filename=filename
    )

end

println("\nAll geometric point clouds have been saved!")
