# Turning a raw cloud into clean, comparable points and choosing landmarks.

"Larger clouds are thinned out at random, because `drop_outliers` compares all pairs."
const MAX_POINTS = 5000

# --- Loading --------------------------------------------------------------------

"Read all clouds from a .jld2 file. Returns a dictionary: name => matrix."
function load_clouds(path)
    clouds = Dict{String, Matrix{Float64}}()
    for (name, points) in load(path)
        clouds[name] = tuples_to_matrix(points)
    end
    return clouds
end

"Convert a list of coordinate tuples to a matrix with one row per point."
function tuples_to_matrix(points)
    cloud = zeros(length(points), length(first(points)))
    for (i, point) in enumerate(points)
        cloud[i, :] .= point
    end
    return cloud
end

# --- Cleaning -------------------------------------------------------------------

"Distances from one point to every point of the cloud."
function distances_to(cloud, point)
    squared = zeros(size(cloud, 1))
    for column in axes(cloud, 2)
        squared .+= (cloud[:, column] .- point[column]) .^ 2
    end
    return sqrt.(squared)
end

"Keep each point only once. Differences below a billionth of the size are ignored."
function drop_duplicates(cloud)
    precision = 1e-9 * rms_radius(cloud)
    precision == 0 && return cloud[1:1, :]        # all points are identical

    # `unique` treats -0.0 and 0.0 as different. Adding 0.0 turns -0.0 into 0.0.
    rounded = round.(cloud / precision) .+ 0.0
    first_occurrences = unique(i -> rounded[i, :], axes(cloud, 1))
    return cloud[first_occurrences, :]
end

"Keep at most `MAX_POINTS` randomly chosen points. The choice is always the same."
function limit_size(cloud)
    n = size(cloud, 1)
    n <= MAX_POINTS && return cloud
    chosen = shuffle(Xoshiro(1), 1:n)[1:MAX_POINTS]
    return cloud[chosen, :]
end

"""
Remove isolated points.

For each point, measure the distance to its 8th nearest neighbour. A point is isolated
if this distance is more than three times larger than for a typical point.
"""
function drop_outliers(cloud; neighbour = 8, factor = 3.0)
    n = size(cloud, 1)
    n <= neighbour && return cloud

    neighbour_distance = zeros(n)
    for i in 1:n
        distances = distances_to(cloud, cloud[i, :])
        # The smallest distance is 0, from the point to itself. The 8th neighbour is 9th.
        neighbour_distance[i] = partialsort(distances, neighbour + 1)
    end

    limit = factor * median(neighbour_distance)
    return cloud[neighbour_distance .<= limit, :]
end

"Move the centroid to the origin and scale the RMS radius to 1."
function normalise(cloud)
    centered = cloud .- mean(cloud, dims = 1)
    return centered / rms_radius(cloud)
end

"All cleaning steps in the right order."
clean(cloud) = normalise(drop_outliers(limit_size(drop_duplicates(cloud))))

# --- Landmarks ------------------------------------------------------------------

"""
Choose `count` well-spread points (farthest point sampling).

Each new landmark is the point that is farthest from all landmarks chosen so far.
"""
function landmarks(cloud, count)
    n = size(cloud, 1)
    n <= count && return cloud

    centroid = vec(mean(cloud, dims = 1))
    chosen = [argmax(distances_to(cloud, centroid))]

    # For every point: distance to the nearest landmark chosen so far.
    nearest = distances_to(cloud, cloud[chosen[1], :])

    while length(chosen) < count
        farthest = argmax(nearest)
        push!(chosen, farthest)
        nearest = min.(nearest, distances_to(cloud, cloud[farthest, :]))
    end
    return cloud[chosen, :]
end
