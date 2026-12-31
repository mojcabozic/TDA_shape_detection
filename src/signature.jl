# From lifetimes to three numbers: real pieces, real loops, real cavities.

# A hole is real if its death is at least this many times larger than its birth.
const LOOP_LIMIT = 2.5
const CAVITY_LIMIT = 1.7

# A gap between pieces is real if it is this many times larger than a typical gap.
const PIECE_LIMIT = 3.0

"Number of holes that live long enough to be real."
function count_holes(holes, limit)
    real_holes = 0
    for (birth, death) in holes
        if death > limit * birth
            real_holes += 1
        end
    end
    return real_holes
end

"""
Number of separate pieces.

Every point starts as its own piece, born at 0, so death / birth cannot be used.
Instead, each death (the moment when two pieces join) is compared with a typical one.
"""
function count_pieces(pieces)
    deaths = [death for (birth, death) in pieces]
    joined = filter(isfinite, deaths)

    never_joined = length(deaths) - length(joined)
    isempty(joined) && return never_joined

    joined_late = count(joined .> PIECE_LIMIT * median(joined))
    return never_joined + joined_late
end

"""
Number of real holes as `(pieces, loops, cavities)`. A torus gives `(1, 2, 1)`.
"""
function signature(points; modulus = 2, cap = 1.0)
    holes = hole_lifetimes(points; modulus, cap)
    return (
        count_pieces(holes.pieces),
        count_holes(holes.loops, LOOP_LIMIT),
        count_holes(holes.cavities, CAVITY_LIMIT),
    )
end
