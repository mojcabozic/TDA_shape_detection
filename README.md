# TDA_shape_detection

Project for the course Topological data analysis at UL FRI.

The program receives a point cloud in R³ or R⁴ and names its shape. It uses persistent
homology, so the answer does not depend on position, rotation or size.

It recognises: segment, disc, potato (perturbed 3-disc), sphere, ellipsoid, circle, band,
solid torus, torus, Klein bottle and projective plane. Everything else is `unknown`.

## Installation

The project was tested with Julia 1.13. In the project folder, start Julia and run:

```
julia> ]
pkg> activate .
pkg> resolve
pkg> instantiate
```

## Use

```julia
using TDA_shape_detection

clouds = load_clouds("examples.jld2")
classify(clouds["cloud5"])
# klein_bottle (1, 2, 1): counting modulo 3 gives (1, 1, 0)
```

A cloud is a matrix with one row per point. The numbers in brackets are the counted
pieces, loops and cavities.

| Command | What it does |
| --- | --- |
| `julia --project=. scripts/classify_provided.jl` | Names the shapes of all saved clouds |
| `julia --project=. --threads=auto scripts/run_experiments.jl 10` | Measures accuracy, writes `results/experiments.csv` |
| `julia --project=. scripts/make_figures.jl` | Draws all figures into `results/` |
| `julia --project=. test/runtests.jl` | Runs the tests |

## Structure

| File | Content |
| --- | --- |
| `src/TDA_shape_detection.jl` | The module that joins all parts |
| `src/shapes.jl` | Test clouds with known names |
| `src/transforms.jl` | Rotation, translation, noise, outliers |
| `src/preprocess.jl` | Loading, cleaning, landmarks |
| `src/persistence.jl` | Births and deaths of holes |
| `src/signature.jl` | Number of real holes |
| `src/probe.jl` | Removing a ball, local dimension |
| `src/classify.jl` | The decision tree |
| `src/silhouette.jl` | Second method, based on persistence silhouettes |

Data: `examples.jld2` holds the five provided clouds, `geometric_pointclouds.jld2` five
generated ones.
