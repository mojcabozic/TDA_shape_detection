# The decision tree: from a raw cloud to the name of its shape.

"How closely we look: number of landmarks and largest distance examined."
struct Look
    landmark_count::Int
    cap::Float64
end

const NORMAL_LOOK = Look(400, 1.0)
const CLOSE_LOOK = Look(800, 0.6)      # finds smaller holes, but trusts noise more

"Result of the classifier: the name, the counted holes and the reason for the name."
struct Answer
    name::Symbol
    holes::NTuple{3, Int}
    reason::String
end

Base.show(io::IO, answer::Answer) =
    print(io, answer.name, " ", answer.holes, ": ", answer.reason)

"""
Name the shape of a raw point cloud (matrix with one row per point).

If the first look finds nothing familiar, or a thick ring that could be a torus with a
thin tube, a second and closer look is used.
"""
function classify(raw_cloud; look = NORMAL_LOOK)
    raw_cloud isa AbstractMatrix || error("The cloud must be a matrix, one row per point.")
    all(isfinite, raw_cloud) || error("The cloud contains NaN or infinite coordinates.")
    if size(drop_duplicates(raw_cloud), 1) < MIN_POINTS
        return Answer(:unknown, (0, 0, 0), "fewer than $MIN_POINTS different points")
    end

    cloud = clean(raw_cloud)
    answer = classify_clean(cloud, look)

    if answer.name in (:unknown, :band, :solid_torus)
        closer_answer = classify_clean(cloud, CLOSE_LOOK)
        closer_answer.name != :unknown && return closer_answer
    end
    return answer
end

"First question: which holes does the whole cloud have?"
function classify_clean(cloud, look)
    points = landmarks(cloud, look.landmark_count)
    holes = signature(points; cap = look.cap)
    pieces, loops, cavities = holes

    pieces > 1       && return Answer(:unknown, holes, "it has $pieces separate pieces")
    holes == (1, 0, 0) && return name_shape_without_holes(cloud, holes, look)
    holes == (1, 0, 1) && return name_shape_around_cavity(cloud, holes, look)
    holes == (1, 1, 0) && return name_ring(cloud, holes)
    holes == (1, 2, 1) && return name_by_counting_modulo_3(points, holes, look)
    holes == (1, 1, 1) && return name_by_counting_modulo_3(points, holes, look)
    return Answer(:unknown, holes, "no known shape has these holes")
end

"""
Segment, disc or potato: remove a small ball from the middle.

A segment falls into 2 pieces, a disc gets 1 loop and a solid gets 1 cavity. The ball
sits on a point of the cloud, because the centroid of a bent shape can lie outside it.
"""
function name_shape_without_holes(cloud, holes, look)
    change = first_change(cloud, central_point(cloud), holes, look)
    change === nothing && return Answer(:unknown, holes, "removing a ball changes nothing")

    reason = "without a ball of radius $(change.radius) it has holes $(change.holes)"
    change.holes == (2, 0, 0) && return Answer(:segment, holes, reason)
    change.holes == (1, 1, 0) && return Answer(:disc, holes, reason)
    change.holes == (1, 0, 1) && return Answer(:potato, holes, reason)
    return Answer(:unknown, holes, reason)
end

"""
Sphere or ellipsoid: grow a ball from the centre of the cavity.

All points of a sphere are equally far away, so the ball never breaks through.
On an ellipsoid it breaks through the flattest sides first and leaves a ring or 2 caps.
"""
function name_shape_around_cavity(cloud, holes, look)
    centroid = vec(mean(cloud, dims = 1))
    change = first_change(cloud, centroid, holes, look)
    change === nothing && return Answer(:sphere, holes, "a growing ball never breaks through")

    reason = "a ball of radius $(change.radius) breaks through and leaves $(change.holes)"
    change.holes in ((1, 1, 0), (2, 0, 0)) && return Answer(:ellipsoid, holes, reason)
    return Answer(:unknown, holes, reason)
end

"Shapes with one loop: they differ only in how thick the ring is."
function name_ring(cloud, holes)
    dimension = local_dimension(cloud)
    reason = "one loop, and the cloud looks $dimension-dimensional from close up"
    dimension == 1 && return Answer(:circle, holes, reason)
    dimension == 2 && return Answer(:band, holes, reason)
    dimension == 3 && return Answer(:solid_torus, holes, reason)
    return Answer(:unknown, holes, reason)
end

"Torus, Klein bottle or projective plane: twisted shapes lose holes modulo 3."
function name_by_counting_modulo_3(points, holes, look)
    holes_mod_3 = signature(points; modulus = 3, cap = look.cap)
    both = (holes, holes_mod_3)

    reason = "counting modulo 3 gives $holes_mod_3"
    both == ((1, 2, 1), (1, 2, 1)) && return Answer(:torus, holes, reason)
    both == ((1, 2, 1), (1, 1, 0)) && return Answer(:klein_bottle, holes, reason)
    both == ((1, 1, 1), (1, 0, 0)) && return Answer(:projective_plane, holes, reason)
    return Answer(:unknown, holes, reason)
end
