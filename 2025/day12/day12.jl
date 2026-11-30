# Description: what was the problem; how did I solve it; and (optionally)
# any thoughts on the problem or how I did.

# ]add https://github.com/jakewilliami/AdventOfCode.jl Statistics LinearAlgebra Combinatorics DataStructures StatsBase IntervalSets OrderedCollections MultidimensionalTools  # TODO: IterTools, ProgressMeter, BenchmarkTools, Memoization
using AdventOfCode.Parsing, AdventOfCode.Multidimensional
# using Base.Iterators
using ProgressMeter
# using Statistics
# using LinearAlgebra
# using Combinatorics
using Memoization
# using DataStructures
# using StatsBase
# using IntervalSets
# using OrderedCollections
# using MultidimensionalTools


### Parse Input ###

const Index = CartesianIndex{2}
const Shape = Set{Index}
const System = Shapes = Vector{Shape}

struct Space
    width::Int
    height::Int
    requirements::Dict{Int, Int}  # system shape index => required count
end

function parse_input(input_file::String)
    S = readchomp(input_file)
    parts = split(S, "\n\n")
    shapes = parts[1:end-1]
    S = Shape[]
    for shape in shapes
        lines = split(shape, "\n")
        popfirst!(lines)
        M = Parsing._lines_into_matrix(lines)
        indices = Set(i - Index(1, 1) for i in CartesianIndices(M) if M[i] == '#')
        push!(S, indices)
    end

    requirements = split(parts[end], "\n")
    R = Space[]
    for requirement in requirements
        w, h, shapes... = Parsing.get_integers(requirement)
        D = Dict{Int, Int}(i => n for (i, n) in enumerate(shapes))
        push!(R, Space(w, h, D))
    end

    return S, R
end


### Shape in Region Functions ###

function apply_shape!(M::BitMatrix, shape::Shape, sᵢ::Index)
    for i in shape
        j = sᵢ + i
        if hasindex(M, j)
            M[j] = true
        end
    end
    return M
end

# Check if a shape fits in some region `M` with starting offset `sᵢ`
function fits(sᵢ::Index, shape::Shape, M::BitMatrix)
    # First, check that all indices would be in bounds
    for i in shape
        j = sᵢ + i
        hasindex(M, j) || return false
    end

    # Then we need to check that no shapes overlap
    M′ = falses(size(M))
    apply_shape!(M′, shape, sᵢ)
    M′ = Matrix{Int8}(M′) .+ M

    # After applying the shape to the matrix, if any positions in the
    # region (matrix) has a count of more than one, then multiple shapes
    # occupy that index, so it is an invalid configuration
    return !any(>(1), M′)
end


### Transformations ###

_map_transformation(f, P::Shape, sz::NTuple{2, Int}) = Shape(f(i, sz) for i in P)

function Base.rotr90(P::Shape, sz::NTuple{2, Int})
    P = [Tuple(i) for i in P]
    rows = [r for (r, _) in P]
    cols = [c for (_, c) in P]

    rmin, rmax = minimum(rows), maximum(rows)
    cmin, cmax = minimum(cols), maximum(cols)

    h = rmax - rmin + 1
    w = cmax - cmin + 1

    norm = Set((r - rmin, c - cmin) for (r,c) in P)

    # (r,c) ⟼ (c, h − 1 − r)
    Set(Index(c, h - 1 - r) for (r, c) in norm)
end

function Base.rotl90(P::Shape, sz::NTuple{2, Int})
    P = [Tuple(i) for i in P]
    rows = [r for (r, _) in P]
    cols = [c for (_, c) in P]

    rmin, rmax = minimum(rows), maximum(rows)
    cmin, cmax = minimum(cols), maximum(cols)

    h = rmax - rmin + 1
    w = cmax - cmin + 1

    norm = Set((r - rmin, c - cmin) for (r,c) in P)

    # (r,c) ⟼ (w − 1 − c, r)
    Set(Index(w - 1 - c, r) for (r, c) in norm)
end

function mirror_along_vert_axis(i::Index, sz::NTuple{2, Int})  # left-right
    n, m = sz
    r, c = Tuple(i)
    return Index(r, m - c + 1)
end

mirror_along_vert_axis(P::Set{Index}, sz::NTuple{2, Int}) =
    _map_transformation(mirror_along_vert_axis, P, sz)

function mirror_along_horiz_axis(i::Index, sz::NTuple{2, Int})  # top-bottom
    n, m = sz
    r, c = Tuple(i)
    return Index(n - r + 1, c)
end

mirror_along_horiz_axis(P::Set{Index}, sz::NTuple{2, Int}) =
    _map_transformation(mirror_along_horiz_axis, P, sz)

Base.rot180(P::Set{Index}, sz::NTuple{2, Int}) = rotl90(rotl90(P, sz), sz)

function shape_permutations(shape::Shape, sz::NTuple{2, Int})
    perms = []

    identity(P::Set{Index}, sz::NTuple{2, Int}) = P
    rotations = (identity, rotl90, rot180, rotr90)

    # rotations only
    for rot in rotations
        push!(perms, rot(shape, sz))
        # push!(perms, (rot(shape, sz), string(rot)))
    end

    # mirror once, then rotate
    mirrored = mirror_along_vert_axis(shape, sz)
    for rot in rotations
        push!(perms, rot(mirrored, sz))
    end

    return unique(perms)
end


### Constraint Solver ###

# TODO: can't we use BFS?
@memoize function solve_(shapes::Shapes, M::BitMatrix, sofar=[])
    isempty(shapes) && return true, sofar, M
    # shape = popfirst!(shapes)
    already_taken = [i for i in CartesianIndices(M) if M[i] == '#']
    shape = first(shapes)
    for i in CartesianIndices(M)
        for shape′ in shape_permutations(shape, size(M))
            i ∈ already_taken && continue
            f = fits(i, shape′, M)
            println("si = $i, $(length(shapes)), $(string(hash(shapes), base=16)[1:7]), $f")
            if f
                M′ = apply_shape!(copy(M), shape′, i)
                return solve(copy(shapes)[2:end], M′, vcat(sofar, i))
            end
        end
    end
    return false, sofar, M
    error("no solution")
end

function solve(shapes::Shapes, M::BitMatrix)
    # Sort shapes by size (largest first) for better pruning
    sort!(shapes, by=s -> length(s), rev = true)
    perms = perms = Dict{Shape, Vector{Shape}}(
        s => shape_permutations(s, size(M)) for s in shapes
    )

    return solve_recursive(shapes, M, perms, Set{UInt64}())
end

# because this is recursive, i think this is dfs?  not bfs?  dfs better i think?  BFS explores all partial placements, even bad ones.  queue grows very large.  DFS is better here, because this is a constraint satisfaction problem, not a shortest-path problem.  DFS allows early failure of options and early successes, and keeps the queue small
function solve_recursive(shapes, M::BitMatrix, perms, seen::Set{UInt64})
    # Success: all shapes placed
    isempty(shapes) && return true

    # Hash current state for memoization
    h = hash(M)
    h ∈ seen && return false
    push!(seen, h)

    # Early termination: not enough space left
    remaining_cells = count(.!M)
    required_cells = sum(length(s) for s in shapes)
    remaining_cells < required_cells && return false

    shape = shapes[1]
    remaining_shapes = @view shapes[2:end]

    # Try each rotation/flip
    for shape′ in perms[shape]
        # Find first valid position (optimization: start from top-left)
        for j in CartesianIndices(M)
            M[j] && continue  # Already occupied

            fits(j, shape′, M) || continue

            # Place shape and recurse
            M′ = apply_shape!(copy(M), shape′, j)

            if solve_recursive(remaining_shapes, M′, perms, seen)
                return true
            end
        end
    end

    return false
end

# Is there an arrangement of these shapes that fit in the region requirement?
function shapes_fit_in_region(shapes::Shapes, req::Space)
    # Step 1: make a grid
    M = falses(req.height, req.width)

    # Step 2: collate required shapes
    S = Shape[]
    for (i, n) in req.requirements
        for _ in 1:n
            push!(S, shapes[i])
        end
    end

    # precompute permutations
    return solve(S, M)

    # Step 3: try to fit them together??
    for i in CartesianIndices(M)
        M′ = copy(M)
        # Step 3.1: for each index, in the Matrix, try and fit together the
        # pieces required, starting at that index
    end
end


### Main ###

function main()
    shapes, requirements = parse_input("data12.txt")

    answer = 0
    @showprogress for req in requirements
        answer += shapes_fit_in_region(shapes, req)
    end

    @assert answer == 425
    println("Part 1: $answer")
end

main()
