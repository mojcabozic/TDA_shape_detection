# Run with:  julia --project=. test/runtests.jl

using TDA_shape_detection
using Random
using Test

const T = TDA_shape_detection            # short name for functions that are not exported
const PROJECT = dirname(@__DIR__)

@testset "TDA_shape_detection" begin

    @testset "births and deaths that can be checked by hand" begin
        square = [0.0 0.0; 1.0 0.0; 1.0 1.0; 0.0 1.0]
        loops = hole_lifetimes(square; cap = 2.0).loops
        @test length(loops) == 1
        @test all(loops[1] .≈ (1, sqrt(2)))          # sides, then diagonals

        diamond = [0.8 0.0; 0.0 0.6; -0.8 0.0; 0.0 -0.6]
        loops = hole_lifetimes(diamond; cap = 2.0).loops
        @test length(loops) == 1
        @test all(loops[1] .≈ (1, 1.2))              # sides, then the shorter diagonal

        octahedron = [1.0 0 0; -1 0 0; 0 1 0; 0 -1 0; 0 0 1; 0 0 -1]
        holes = hole_lifetimes(octahedron; cap = 3.0)
        @test isempty(holes.loops)
        @test length(holes.cavities) == 1
        @test all(holes.cavities[1] .≈ (sqrt(2), 2))

        # Two pieces that never join must be counted, although their deaths are infinite.
        left = [0.01 * i for i in 1:20, _ in 1:1]
        two_pieces = hcat(vcat(left, left .+ 5), zeros(40))
        @test signature(two_pieces) == (2, 0, 0)
    end

    @testset "cleaning" begin
        clouds = load_clouds(joinpath(PROJECT, "examples.jld2"))
        @test size(T.drop_duplicates(clouds["cloud1"]), 1) == 1250
        @test size(T.drop_duplicates(clouds["cloud2"]), 1) == 625

        Random.seed!(1)
        cloud = make_shape(:sphere, 1000)
        cleaned = clean(vcat(cloud, [9.0 9.0 9.0]))
        @test size(cleaned, 1) == 1000               # the stray point is gone
        @test T.rms_radius(cleaned) ≈ 1

        moved = translate(rotate_randomly(cloud), [5.0, -3.0, 2.0])
        @test T.distances_to(moved, moved[1, :]) ≈ T.distances_to(cloud, cloud[1, :])
        @test size(unique(landmarks(cloud, 200), dims = 1), 1) == 200
    end

    @testset "silhouette" begin
        curve = silhouette([(0.2, 0.6)], [0.0, 0.2, 0.3, 0.4, 0.6, 1.0])
        @test curve ≈ [0, 0, 0.1, 0.2, 0, 0] atol = 1e-12
        @test all(silhouette([]) .== 0)
    end

    @testset "local dimension" begin
        Random.seed!(1)
        @test T.local_dimension(clean(make_shape(:circle))) == 1
        @test T.local_dimension(clean(make_shape(:cylinder))) == 2
        @test T.local_dimension(clean(make_shape(:potato))) == 3
    end

    @testset "provided clouds" begin
        clouds = load_clouds(joinpath(PROJECT, "examples.jld2"))
        @test classify(clouds["cloud1"]).name == :sphere
        @test classify(clouds["cloud2"]).name == :projective_plane
        @test classify(clouds["cloud3"]).name == :torus
        @test classify(clouds["cloud4"]).name == :torus
        @test classify(clouds["cloud5"]).name == :klein_bottle
    end

    @testset "all shapes, rotated and moved" begin
        for shape in vcat(MAIN_SHAPES, EXTRA_SHAPES)
            Random.seed!(1)
            cloud = rotate_randomly(make_shape(shape)) .+ 7
            @testset "$shape" begin
                @test classify(cloud).name == expected_answer(shape)
            end
        end
    end

    @testset "unusual input" begin
        Random.seed!(1)
        @test classify(rand(10, 3)).name == :unknown                 # too few points
        @test classify(ones(500, 3)).name == :unknown                # all points identical
        @test_throws ErrorException classify([NaN 0.0; 1.0 2.0])
        @test_throws ErrorException classify([(0.0, 1.0), (1.0, 0.0)])   # not a matrix

        circle = make_shape(:circle)
        @test classify(circle[:, 1:2]).name == :circle               # 2D points
        @test classify(1e-8 * circle).name == :circle                # very small shape
        @test classify(1e6 * circle).name == :circle                 # very large shape
        @test classify(make_shape(:disc, 20_000)).name == :disc      # many points
        @test classify(round.(Int, 1000 * make_shape(:sphere))).name == :sphere   # integers
    end

end
