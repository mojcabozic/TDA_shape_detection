# Two ways to look inside a shape: remove a ball, or measure how thick it is.

"Radii of the removed ball, from small to large. A normalised cloud has RMS radius 1."
const BALL_RADII = 0.3:0.1:0.9

"With fewer points than this, holes cannot be counted reliably."
const MIN_POINTS = 50

"The point of the cloud that is closest to the centroid."
function central_point(cloud)
    centroid = vec(mean(cloud, dims = 1))
    return cloud[argmin(distances_to(cloud, centroid)), :]
end

"Keep only the points outside a ball."
remove_ball(cloud, center, radius) = cloud[distances_to(cloud, center) .> radius, :]

"""
Remove a growing ball until the holes of the cloud change.

Returns the first signature that differs from `before`, and the radius of that ball.
Returns `nothing` if the holes never change.
"""
function first_change(cloud, center, before, look)
    for radius in BALL_RADII
        rest = remove_ball(cloud, center, radius)
        size(rest, 1) < MIN_POINTS && return nothing

        after = signature(landmarks(rest, look.landmark_count); cap = look.cap)
        after != before && return (holes = after, radius = radius)
    end
    return nothing
end

"""
Typical local dimension: 1 for a curve, 2 for a surface, 3 for a solid.

Around each of 100 well-spread centres we take the points within `radius` and measure
their spread in every direction. A direction counts if its spread is at least 20 % of
the largest one: a curve is long in one direction, a surface in two, a solid in three.
"""
function local_dimension(cloud; radius = 0.35, share = 0.2)
    dimensions = Int[]
    for center in eachrow(landmarks(cloud, 100))
        nearby = cloud[distances_to(cloud, center) .<= radius, :]
        size(nearby, 1) < 10 && continue

        spreads = eigvals(Symmetric(cov(nearby)))
        push!(dimensions, count(spreads .> share * maximum(spreads)))
    end
    isempty(dimensions) && return 0
    return round(Int, median(dimensions))
end
