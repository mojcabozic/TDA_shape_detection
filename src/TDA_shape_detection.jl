"""
Recognises shapes from point clouds with persistent homology.

A cloud is always a matrix with one row per point and one column per coordinate.
"""
module TDA_shape_detection

using LinearAlgebra
using Random
using Statistics
using JLD2
using Ripserer

include("shapes.jl")        # test clouds with known names
include("transforms.jl")    # rotation, translation, noise, outliers
include("preprocess.jl")    # loading, cleaning, choosing landmarks
include("persistence.jl")   # births and deaths of holes
include("signature.jl")     # number of real holes
include("probe.jl")         # removing a ball, measuring thickness
include("classify.jl")      # the decision tree
include("silhouette.jl")    # second method, used for comparison

export make_shape, expected_answer, MAIN_SHAPES, EXTRA_SHAPES
export rotate_randomly, translate, add_noise, add_outliers
export load_clouds, clean, landmarks
export hole_lifetimes, signature
export classify, Look, NORMAL_LOOK, CLOSE_LOOK
export silhouette, fingerprint, build_references, classify_by_silhouette

end
