# Test clouds with known names.
# Every function returns a matrix with n rows, one row per point.

"Random angle between 0 and 2π."
random_angle() = 2π * rand()

"Random point on the unit sphere."
function random_direction()
    v = randn(3)
    return v / norm(v)
end

"Call `make_point` n times and stack the resulting points as rows of a matrix."
function build_cloud(make_point, n)
    cloud = zeros(n, length(make_point()))
    for i in 1:n
        cloud[i, :] = make_point()
    end
    return cloud
end

# --- Shapes that can be shrunk to a point ---------------------------------------

segment(n) = build_cloud(n) do
    [4 * rand() - 2, 0.025 * randn(), 0.025 * randn()]
end

"Flat disc. With `width < 1` it becomes an oval."
disc(n; width = 1.0) = build_cloud(n) do
    angle = random_angle()
    radius = sqrt(rand())          # the square root spreads points evenly over the area
    [radius * cos(angle), width * radius * sin(angle), 0.015 * randn()]
end

"Solid ball with a bumpy surface."
potato(n) = build_cloud(n) do
    x, y, z = random_direction()
    angle = atan(y, x)
    surface = 1.0 + 0.18 * sin(3angle) * sqrt(x^2 + y^2) + 0.12 * cos(4angle) * z
    radius = surface * cbrt(rand())   # the cube root spreads points evenly over the volume
    radius * [x, y, z]
end

"Solid ellipsoid, three times longer than wide: a stretched potato."
cigar(n) = build_cloud(n) do
    cbrt(rand()) * random_direction() .* [3.0, 1.0, 1.0]
end

oval_disc(n) = disc(n; width = 0.5)

"Part of a circle, slightly thick: a bent segment."
crescent(n) = build_cloud(n) do
    angle = 1.5π * rand()
    [cos(angle), sin(angle), 0.0] + 0.03 * randn(3)
end

"Half of a sphere: a bent disc."
bowl(n) = build_cloud(n) do
    x, y, z = random_direction()
    [x, y, abs(z)]
end

"Three thin arms that meet in one point."
star(n) = build_cloud(n) do
    angle = rand([0.0, 2π / 3, 4π / 3])
    radius = rand()
    [radius * cos(angle), radius * sin(angle), 0.0] + 0.015 * randn(3)
end

# --- Closed surfaces around one cavity ------------------------------------------

sphere(n) = build_cloud(random_direction, n)

"Hollow ellipsoid with half-lengths a, b, c."
ellipsoid(n; a = 2.0, b = 0.9, c = 0.5) = build_cloud(n) do
    random_direction() .* [a, b, c]
end

hollow_cube(n) = build_cloud(n) do
    point = 2 * rand(3) .- 1
    point[rand(1:3)] = rand([-1.0, 1.0])   # push the point onto one of the six faces
    point
end

function two_spheres(n)
    cloud = sphere(n)
    cloud[1:(n ÷ 2), 1] .+= 3.0            # move the first half to the side
    return cloud
end

# --- Shapes with one loop -------------------------------------------------------

circle(n) = build_cloud(n) do
    angle = random_angle()
    [cos(angle), sin(angle), 0.0]
end

cylinder(n) = build_cloud(n) do
    angle = random_angle()
    [cos(angle), sin(angle), 2 * rand() - 1]
end

"Flat disc with a hole in the middle."
annulus(n) = build_cloud(n) do
    angle = random_angle()
    radius = sqrt(0.25 + 0.75 * rand())
    [radius * cos(angle), radius * sin(angle), 0.0]
end

moebius_band(n) = build_cloud(n) do
    angle = random_angle()
    across = 0.8 * rand() - 0.4
    radius = 1 + across * cos(angle / 2)
    [radius * cos(angle), radius * sin(angle), across * sin(angle / 2)]
end

solid_torus(n) = build_cloud(n) do
    u, v = random_angle(), random_angle()
    tube = 0.7 * sqrt(rand())
    [(2 + tube * cos(v)) * cos(u), (2 + tube * cos(v)) * sin(u), tube * sin(v)]
end

# --- Shapes with several loops --------------------------------------------------

"Doughnut surface. R is the size of the ring, r the thickness of the tube."
torus(n; R = 2.0, r = 1.0) = build_cloud(n) do
    u, v = random_angle(), random_angle()
    [(R + r * cos(v)) * cos(u), (R + r * cos(v)) * sin(u), r * sin(v)]
end

"Torus with a thin tube, which is easy to mistake for a circle."
thin_torus(n) = torus(n; r = 0.5)

"Two circles that touch in one point."
figure_eight(n) = build_cloud(n) do
    angle = random_angle()
    [cos(angle) + rand([-1.0, 1.0]), sin(angle), 0.0]
end

"Torus in four dimensions, where both of its circles have the same size."
flat_torus(n) = build_cloud(n) do
    u, v = random_angle(), random_angle()
    [cos(u), sin(u), cos(v), sin(v)]
end

klein_bottle(n) = build_cloud(n) do
    u, v = random_angle(), random_angle()
    ring = 2 + cos(v)
    [ring * cos(u), ring * sin(u), sin(v) * cos(u / 2), sin(v) * sin(u / 2)]
end

"Sphere on which opposite points are glued together."
projective_plane(n) = build_cloud(n) do
    x, y, z = random_direction()
    [x^2 - y^2, x * y, x * z, y * z]      # the same for (x, y, z) and (-x, -y, -z)
end

# --- Access by name -------------------------------------------------------------

"""
All shapes: name => (function that makes it, answer that the classifier should give).

Some shapes share one answer, because topology treats them as the same shape:
a cigar is a stretched potato, and a crescent is a bent segment.
"""
const SHAPES = Dict(
    :segment          => (segment,          :segment),
    :disc             => (disc,             :disc),
    :potato           => (potato,           :potato),
    :ellipsoid        => (ellipsoid,        :ellipsoid),
    :sphere           => (sphere,           :sphere),
    :circle           => (circle,           :circle),
    :torus            => (torus,            :torus),
    :flat_torus       => (flat_torus,       :torus),
    :klein_bottle     => (klein_bottle,     :klein_bottle),
    :projective_plane => (projective_plane, :projective_plane),

    :cigar            => (cigar,            :potato),
    :oval_disc        => (oval_disc,        :disc),
    :bowl             => (bowl,             :disc),
    :crescent         => (crescent,         :segment),
    :cylinder         => (cylinder,         :band),
    :annulus          => (annulus,          :band),
    :moebius_band     => (moebius_band,     :band),
    :solid_torus      => (solid_torus,      :solid_torus),
    :thin_torus       => (thin_torus,       :torus),
    :two_spheres      => (two_spheres,      :unknown),
    :figure_eight     => (figure_eight,     :unknown),
    :hollow_cube      => (hollow_cube,      :unknown),
    :star             => (star,             :unknown),
)

"The ten shapes that the project is about."
const MAIN_SHAPES = [
    :segment, :disc, :potato, :ellipsoid, :sphere, :circle,
    :torus, :flat_torus, :klein_bottle, :projective_plane,
]

"Shapes chosen because they are easy to confuse with the main ones."
const EXTRA_SHAPES = [
    :cigar, :oval_disc, :bowl, :crescent,
    :cylinder, :annulus, :moebius_band, :solid_torus, :thin_torus,
    :two_spheres, :figure_eight, :hollow_cube, :star,
]

"Make a cloud of the shape called `name` with n points."
function make_shape(name, n = 2500)
    make, _ = SHAPES[name]
    return make(n)
end

"The answer that the classifier should give for the shape called `name`."
function expected_answer(name)
    _, answer = SHAPES[name]
    return answer
end
