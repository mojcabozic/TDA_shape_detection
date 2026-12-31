# Persistent homology of a small cloud, computed by the package Ripserer.

"""
Birth and death of every hole in the growing Rips complex.

- `modulus`: arithmetic used for counting, 2 or 3
- `cap`: largest distance between points that is examined

Returns three lists of `(birth, death)` pairs: `pieces`, `loops` and `cavities`.
"""
function hole_lifetimes(points; modulus = 2, cap = 1.0)
    rows = [Tuple(row) for row in eachrow(points)]        # the format Ripserer expects
    diagrams = ripserer(rows; dim_max = 2, modulus = modulus, threshold = cap)

    pieces   = birth_death_pairs(diagrams[1])
    loops    = birth_death_pairs(diagrams[2])
    cavities = birth_death_pairs(diagrams[3])

    # Infinite death means "still open at the cap". For pieces we keep the infinity,
    # because it tells us that two pieces never join.
    return (
        pieces   = pieces,
        loops    = [(birth, min(death, cap)) for (birth, death) in loops],
        cavities = [(birth, min(death, cap)) for (birth, death) in cavities],
    )
end

birth_death_pairs(diagram) =
    [(Float64(birth(hole)), Float64(death(hole))) for hole in diagram]
