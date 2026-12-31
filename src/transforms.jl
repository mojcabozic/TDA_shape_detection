# Changes that should not affect the answer of the classifier.

"Typical distance of a point from the centroid (root of the mean squared distance)."
function rms_radius(cloud)
    centered = cloud .- mean(cloud, dims = 1)
    squared_distances = sum(centered .^ 2, dims = 2)
    return sqrt(mean(squared_distances))
end

"Rotate (and possibly mirror) the cloud in a random direction. Works in any dimension."
function rotate_randomly(cloud)
    dimension = size(cloud, 2)
    rotation = Matrix(qr(randn(dimension, dimension)).Q)
    return cloud * rotation
end

"Move every point by the vector `shift`."
translate(cloud, shift) = cloud .+ shift'

"Move every point randomly. `level = 0.03` means 3 % of the RMS radius."
add_noise(cloud, level) = cloud .+ level * rms_radius(cloud) * randn(size(cloud))

"Add random stray points. `share = 0.01` adds one stray point per 100 points."
function add_outliers(cloud, share)
    n, dimension = size(cloud)
    count = round(Int, share * n)
    center = mean(cloud, dims = 1)
    half_width = maximum(abs.(cloud .- center))
    stray_points = center .+ half_width * (2 * rand(count, dimension) .- 1)
    return vcat(cloud, stray_points)
end
