# Second method: compare curves instead of counting holes.

"Distances at which a silhouette is evaluated."
const SILHOUETTE_GRID = range(0, 1, length = 100)

"""
Persistence silhouette of a list of `(birth, death)` pairs, evaluated on `grid`.

Each hole gives a triangle: 0 at birth, highest in the middle of its life, 0 at death.
The silhouette is the average triangle, where long-lived holes have a larger weight.
"""
function silhouette(holes, grid = SILHOUETTE_GRID)
    curve = zeros(length(grid))
    total_weight = 0.0

    for (birth, death) in holes
        weight = death - birth
        total_weight += weight
        for (i, distance) in enumerate(grid)
            height = min(distance - birth, death - distance)
            if height > 0
                curve[i] += weight * height
            end
        end
    end

    total_weight == 0 && return curve
    return curve / total_weight
end

"""
Four silhouettes joined into one long vector: loops and cavities of the whole cloud
(modulo 2 and modulo 3).
"""
function fingerprint(raw_cloud; look = NORMAL_LOOK)
    points = landmarks(clean(raw_cloud), look.landmark_count)
    curves = Vector{Float64}[]
    for modulus in (2, 3)
        holes = hole_lifetimes(points; modulus, cap = look.cap)
        push!(curves, silhouette(holes.loops))
        push!(curves, silhouette(holes.cavities))
    end
    return reduce(vcat, curves)
end

"Fingerprints of clouds with known names, for several noise levels."
function build_references(names; noise_levels = (0.0, 0.02, 0.04), copies = 2)
    references = Tuple{Symbol, Vector{Float64}}[]
    for name in names, level in noise_levels, _ in 1:copies
        cloud = add_noise(make_shape(name), level)
        push!(references, (name, fingerprint(cloud)))
    end
    return references
end

"Name of the reference whose fingerprint is closest to the fingerprint of the cloud."
function classify_by_silhouette(raw_cloud, references)
    own = fingerprint(raw_cloud)
    differences = [mean(abs.(own - other)) for (name, other) in references]
    name, _ = references[argmin(differences)]
    return expected_answer(name)
end
