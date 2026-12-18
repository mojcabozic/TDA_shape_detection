using GLMakie
using JLD2
using MiniQhull   # ] add MiniQhull

# --- helpers ---------------------------------------------------------------

cloud_to_matrix(cloud) = reduce(vcat, [permutedims(collect(Float64, p)) for p in cloud])

"""
    delaunay_triangulation(cloud) -> (P, vals, tets)

P    : n×3 matrix of xyz coordinates
vals : 4th coordinate (or `nothing` for 3D clouds)
tets : 4×m matrix of tetrahedra (1-based vertex indices into P)
"""
function delaunay_triangulation(cloud)
    X = cloud_to_matrix(cloud)
    d = size(X, 2)
    d in (3, 4) || error("Expected 3D or 4D points, got $(d)D")

    P    = X[:, 1:3]
    vals = d == 4 ? X[:, 4] : nothing

    tets = Int.(delaunay(permutedims(P)))   # MiniQhull wants d×n input
    return P, vals, tets
end

# faces that belong to exactly one tetrahedron = outer surface of the triangulation
function boundary_faces(tets)
    counts = Dict{NTuple{3,Int},Int}()
    for t in eachcol(tets)
        for f in ((1,2,3), (1,2,4), (1,3,4), (2,3,4))
            key = Tuple(sort!([t[f[1]], t[f[2]], t[f[3]]]))
            counts[key] = get(counts, key, 0) + 1
        end
    end
    return [k for (k, v) in counts if v == 1]
end

function unique_edges(tets)
    edges = Set{NTuple{2,Int}}()
    for t in eachcol(tets), i in 1:3, j in i+1:4
        push!(edges, minmax(t[i], t[j]))
    end
    return collect(edges)
end

# --- main function ---------------------------------------------------------

"""
    visualize_delaunay(cloud; name, filename, edges = :boundary, surface = true)

edges   : `:boundary` (edges of the outer surface), `:all` (full tetrahedral
          mesh, can be messy/slow for big clouds) or `:none`
surface : draw the translucent boundary surface
"""
function visualize_delaunay(cloud; name="Delaunay triangulation",
                            filename="delaunay.png",
                            edges=:boundary, surface=true)

    P, vals, tets = delaunay_triangulation(cloud)
    pts = Point3f.(P[:,1], P[:,2], P[:,3])
    bfaces = boundary_faces(tets)

    println(name, ": ", size(P, 1), " points, ",
            size(tets, 2), " tetrahedra, ",
            length(bfaces), " boundary triangles")

    fig = Figure(size=(1200, 900))
    ax = Axis3(fig[1,1], title=name, xlabel="X", ylabel="Y", zlabel="Z",
               aspect=:data)

    color = vals === nothing ? :steelblue : vals
    cmap  = :viridis

    # translucent boundary surface
    if surface && !isempty(bfaces)
        faces = [GLTriangleFace(f...) for f in bfaces]
        m = mesh!(ax, pts, faces; color=color, colormap=cmap,
                  transparency=true, alpha=0.35)
    end

    # wireframe
    if edges != :none
        E = edges == :all ? unique_edges(tets) :
            unique!(vcat([[minmax(f[1],f[2]), minmax(f[1],f[3]), minmax(f[2],f[3])]
                          for f in bfaces]...))
        segs = Point3f[]
        for (a, b) in E
            push!(segs, pts[a], pts[b])
        end
        linesegments!(ax, segs; color=(:black, edges == :all ? 0.15 : 0.5),
                      linewidth=0.7)
    end

    sc = scatter!(ax, pts; color=color, colormap=cmap, markersize=5)

    vals !== nothing && Colorbar(fig[1,2], sc, label="Coordinate 4")

    save(filename, fig)
    println("Saved visualization to: ", abspath(filename))
    return fig
end

# --- usage -----------------------------------------------------------------

data = load("examples.jld2")

for i in 1:5
    visualize_delaunay(data["cloud$i"];
                       name="Delaunay – Point Cloud $i",
                       filename="delaunay$i.png")
end