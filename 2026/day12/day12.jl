# Description: what was the problem; how did I solve it; and (optionally)
# any thoughts on the problem or how I did.

# ]add https://github.com/jakewilliami/AdventOfCode.jl Statistics LinearAlgebra Combinatorics DataStructures StatsBase IntervalSets OrderedCollections MultidimensionalTools
# TODO: ]add IterTools, ProgressMeter, BenchmarkTools, Memoization
using AdventOfCode.Parsing, AdventOfCode.Multidimensional
using Base.Iterators
using Statistics
using LinearAlgebra
using Combinatorics
using DataStructures
using StatsBase
using IntervalSets
using OrderedCollections
using MultidimensionalTools
using Graphs
using SimpleWeightedGraphs
using SparseArrays


### Parse Input ###

const Index = CartesianIndex{2}

function parse_input(input_file::String)
    # M = readlines_into_char_matrix(input_file)
    S = strip(read(input_file, String))
    # L = strip.(readlines(input_file))
    P = strip.(split(S, "\n\n"))
    D = Dict()
    i = 1
    while i <= length(P)
        @assert startswith(P[i], "Room")
        M1 = Parsing._lines_into_matrix(split(P[i + 1], '\n'))
        M2 = Parsing._lines_into_matrix(split(P[i + 2], '\n'))
        name = P[i][7:end-2]
        @assert isone(length(name))
        #         (recusive, mundane)
        D[only(name)] = (M1, M2)
        i += 3
    end

    # every room in recursive mode should exist
    for (k, (M1, M2)) in D
        for c in M1
            @assert haskey(D, c) c
        end
    end

    # L = get_integers.(L)
    return D
end


### Part 1 ###

function wall_indices_(M)
    #=D1 = Dict(
        INDEX_UP => view(A, firstindex(A, 1), :),
        INDEX_RIGHT => view(A, :, lastindex(A, 2)),
        INDEX_DOWN => view(A, lastindex(A, 1), :),
        INDEX_LEFT => view(A, :, firstindex(A, 2)),
    )=#
    R = CartesianIndices(M)
    D = Dict(
        INDEX_UP => R[begin, :],
        INDEX_RIGHT => R[:, end],
        INDEX_DOWN => R[end, :],
        INDEX_LEFT => R[:, begin],
    )
    return D
end

# TODO: does this work for all INDEX_*?
#=function boundary_slice(A, direction::CartesianIndex)
    d = findfirst(!iszero, Tuple(direction))
    d === nothing && throw(ArgumentError("direction must have a nonzero component"))

    edge = direction[d] < 0 ? first(axes(A, d)) : last(axes(A, d))
    inds = ntuple(k -> k == d ? edge : Colon(), ndims(A))
    return view(A, inds...)  # or selectdim(A, k, edge)?
end=#
# TODO: add this to my adventofcode package?
# TODO: go over all this year and find what I should pull into package?
function boundary_indices(A::AbstractArray{<:Any, N}, d::CartesianIndex{N}) where {N}
    Multidimensional._is_cardinal(d) || throw(ArgumentError("$d is not a cardinal direction"))
    k = findfirst(!iszero, Tuple(d))
    edge = d[k] < 0 ? first(axes(A, k)) : last(axes(A, k))
    return CartesianIndices(ntuple(j -> j == k ? (edge:edge) : axes(A, j), Val(N)))
end
wall_indices(M) = Dict(d => boundary_indices(M, d) for d in cardinal_directions(ndims(M)))
left_cells(M)  = filter(p -> M[p] == '.', boundary_indices(M, INDEX_LEFT))
right_cells(M) = filter(p -> M[p] == '.', boundary_indices(M, INDEX_RIGHT))

function doorways(M)
    # we must have been given the mundane map
    @assert all(c ∈ ('.', '#') for c in M)
    D = Dict{Index, Index}()

    for (d, wall) in wall_indices(M)
        doors = filter(p -> M[p] == '.', wall)
        @assert isone(length(doors))
        D[d] = only(doors)
    end

    D
end

function doorways_(M)
    # we must have been given the mundane map
    @assert all(c ∈ ('.', '#') for c in M)
    D1 = wall_indices(M)

    D2 = Dict()
    for (d, wall) in D1
        @assert isone(count(p -> M[p] == '.', wall))
        i = findfirst(p -> M[p] == '.', wall)
        @assert !isnothing(i)
        D2[d] = i
    end

    D2
end

function expand_recursive_room(M, D)
    @assert all(c ∈ keys(D) for c in M)
    # hcat(A, B)
    rows = []
    for row in eachrow(M)
        row′ = []
        for c in row
            push!(row′, D[c][2])
        end
        push!(rows, hcat(row′...))
    end
    return vcat(rows...)
end

# You can enter the workshop by starting on any empty space in the leftmost column
function find_starts(M)
    @assert all(c ∈ ('.', '#') for c in M)
    I = wall_indices(M)[INDEX_LEFT]
    I′ = findall(p -> M[p] == '.', I)
    @assert !isnothing(I′)
    return [I[i] for i in I′]
end

# The receiving department in the back of the workshop can be reached by ending on any empty space in the rightmost column
function find_path(M, start)
    Q, seen = Queue{Any}(), Set()
    enqueue!(Q, (start, 0))

    while !isempty(Q)
        i, n = dequeue!(Q)

        # ensure we have not seen this one before
        i ∉ seen || continue
        push!(seen, i)

        # we found a solution; I think because of how we queue it must be a path
        i[2] == last(axes(M, 2)) && return (i, n)

        for d in cardinal_directions(ndims(M))
            j = i + d
            hasindex(M, j) || continue
            M[j] == '.' || continue
            enqueue!(Q, (j, n + 1))
        end
    end
end

# for any start find the paths from there
function find_paths(M)
    D = Dict()
    for s in find_starts(M)
        D[s] = find_path(M, s)
    end
    return D
end

# TODO
# BFS distance from `start` to every reachable '.' cell in the room
function distances_from(M, start)
    dist = Dict{Index, Int}(start => 0)
    Q = Queue{Index}()
    enqueue!(Q, start)
    while !isempty(Q)
        i = dequeue!(Q)
        for d in cardinal_directions(ndims(M))
            j = i + d
            hasindex(M, j) || continue
            M[j] == '.' || continue
            haskey(dist, j) && continue
            dist[j] = dist[i] + 1
            enqueue!(Q, j)
        end
    end
    return dist
end

# we just care about distances between "doors" (the entry points in the walls).  from this we can kind of compress each room into just its doors, in a way.  the result R[(a, b)] is the number of steps from door at wall a (direction) to door at wall b (direction).  the distances kind of become the weights for taking this path
function reduce_room(M)
    doors, R = doorways(M), Dict()

    for (d1, c1) in doors
        dist = distances_from(M, c1)
        for (d2, c2) in doors
            haskey(dist, c2) && (R[(d1, d2)] = dist[c2])
        end
    end

    return R
end

function enrich_input(data)
    D2 = Dict()
    for (name, (recursive, mundane)) in data
        reduced = reduce_room(mundane)
        D2[name] = (recursive, mundane, reduced)
    end
    return D2
end

# TODO
# Returns (n, edges, source, sink), where edges is a Vector of (u, v, weight).
# Nodes are the doors (room position, direction) plus a virtual source and sink.
function door_edges(M, data)
    doors = Dict(c => doorways(m) for (c, (_, m, _)) in data)

    ids = Dict{Tuple{Index, Index}, Int}()
    for pos in CartesianIndices(M), d in keys(doors[M[pos]])
        ids[(pos, d)] = length(ids) + 1
    end
    source, sink = length(ids) + 1, length(ids) + 2
    edges = Tuple{Int, Int, Int}[]

    for pos in CartesianIndices(M)
        c = M[pos]
        _, m, reduced = data[c]

        # inside a room: door to door
        for ((d1, d2), w) in reduced
            d1 == d2 && continue
            push!(edges, (ids[(pos, d1)], ids[(pos, d2)], w))
        end

        # between rooms: step out of door d, arrive at neighbour's door -d
        for d in keys(doors[c])
            nb = pos + d
            checkbounds(Bool, M, nb) || continue
            push!(edges, (ids[(pos, d)], ids[(nb, -d)], 1))
        end

        # virtual source / sink, only at the edges of the whole map
        if pos[2] == first(axes(M, 2))
            for s in left_cells(m)
                dist = distances_from(m, s)
                for (d, cell) in doors[c]
                    haskey(dist, cell) && push!(edges, (source, ids[(pos, d)], dist[cell]))
                end
            end
        end
        if pos[2] == last(axes(M, 2))
            for t in right_cells(m)
                dist = distances_from(m, t)
                for (d, cell) in doors[c]
                    haskey(dist, cell) && push!(edges, (ids[(pos, d)], sink, dist[cell]))
                end
            end
        end
    end

    return length(ids) + 2, edges, source, sink
end

# TODO
function fewest_steps_weighted(M, data)
    n, edges, source, sink = door_edges(M, data)
    G = SimpleWeightedDiGraph(n)

    for (u, v, w) in edges
        # a zero weight means "no edge" in SimpleWeightedGraphs, and a start or end
        # cell can itself be a door (distance 0). Pad those edges by 1, remove it later.
        w += (u == source || v == sink)
        # add_edge! overwrites, but several start/end cells can reach the same door, so keep the min
        old = get_weight(G, u, v)  # 0 if there is no edge
        (iszero(old) || w < old) && add_edge!(G, u, v, w)
    end

    return dijkstra_shortest_paths(G, source).dists[sink] - 2
end

# TODO
function fewest_steps_plain(M, data)
    n, edges, source, sink = door_edges(M, data)
    us, vs, ws = first.(edges), getindex.(edges, 2), last.(edges)

    G = SimpleDiGraph(n)
    for (u, v) in zip(us, vs)
        add_edge!(G, u, v)  # duplicates are ignored
    end

    # sparse() keeps explicit zeros, and `min` resolves duplicate (u, v) pairs
    # TODO: do we need sparse here?  only for non-weighted graph i think
    distmx = sparse(us, vs, ws, n, n, min)

    return dijkstra_shortest_paths(G, source, distmx).dists[sink]
end

# TODO
# One recursive expansion: replace each room name with that room's recursive template.
# Names in, names out (unlike expand_recursive_room, which goes all the way to walls/floor).
function expand_names(M, data)
    return vcat((hcat((data[c][1] for c in row)...) for row in eachrow(M))...)
end

# TODO
# Slow reference answer: fully deploy to walls/floor, BFS from every start, take the min
function brute_force(M, data)
    m = expand_recursive_room(M, data)
    results = filter(!isnothing, [find_path(m, s) for s in find_starts(m)])
    return minimum(last, results)  # find_path returns (cell, steps)
end

# TODO
# the template cell in the middle of side `d` (e.g. top-middle for INDEX_UP)
function middle_room(template, d)
    I = collect(boundary_indices(template, d))   # from our earlier function
    return I[cld(length(I), 2)]
end

# TODO
# Treat a recursive template as one big room. `summaries[c]` is the door-to-door
# table (Dict{(d1, d2) => steps}) for room type c one level down.
function compose(template, summaries)
    ids = Dict{Tuple{Index, Index}, Int}()       # (template position, door) => node
    for pos in CartesianIndices(template), d in cardinal_directions(2)
        ids[(pos, d)] = length(ids) + 1
    end

    # G = SimpleDiGraph(length(ids))
    G = SimpleWeightedDiGraph(length(ids))
    # W = zeros(Int, length(ids), length(ids))     # only read along edges that exist in G

    for pos in CartesianIndices(template)
        # inside this room: door to door
        for ((d1, d2), w) in summaries[template[pos]]
            d1 == d2 && continue
            u, v = ids[(pos, d1)], ids[(pos, d2)]
            # add_edge!(G, u, v); W[u, v] = w
            add_edge!(G, u, v, w)
        end
        # step into the neighbour: my door d meets its door -d
        for d in cardinal_directions(2)
            nb = pos + d
            checkbounds(Bool, template, nb) || continue
            u, v = ids[(pos, d)], ids[(nb, -d)]
            # add_edge!(G, u, v); W[u, v] = 1
            add_edge!(G, u, v, 1)
        end
    end

    # the new "room" has the middle door of each side as its doors
    ports = Dict(d => ids[(middle_room(template, d), d)] for d in cardinal_directions(2))
    summary = Dict{Tuple{Index, Index}, Int}()
    for d1 in cardinal_directions(2)
        dist = dijkstra_shortest_paths(G, ports[d1]).dists
        # dist = dijkstra_shortest_paths(G, ports[d1], W).dists
        for d2 in cardinal_directions(2)
            dist[ports[d2]] < typemax(Int) && (summary[(d1, d2)] = dist[ports[d2]])
        end
    end
    return summary
end

# TODO
# `data` is your enriched input: name => (recursive, mundane, reduced)
function fewest_steps(data, expansions)
    summaries = Dict(c => reduced for (c, (_, _, reduced)) in data)  # single rooms
    for _ in 1:(expansions + 1)    # the initial grid counts as one level
        summaries = Dict(c => compose(data[c][1], summaries) for c in keys(data))
    end
    return summaries['T'][(INDEX_LEFT, INDEX_RIGHT)]
end

function part1(data)
    data = enrich_input(data)
    #=T = data['T'][1]  # the recursive 5x5 grid of room names

    # No expansions: a 25x25 mundane map, known answer 40
    @assert brute_force(T, data) == 40
    @assert fewest_steps_plain(T, data) == 40

    # One expansion: 25x25 grid of names, 125x125 mundane map
    M1 = expand_names(T, data)
    fast = fewest_steps_plain(M1, data)
    slow = brute_force(M1, data)
    println("1 expansion: fast = $fast, brute force = $slow")
    @assert fast == slow

    # Swap in fewest_steps_weighted to compare the two implementations
    @assert fewest_steps_weighted(M1, data) == fast
    =#

    # @assert fewest_steps(data, 0) == 40
    # @assert fewest_steps(data, 8) == 19472200
    fewest_steps(data, 8)
end


function showmatrix(M)
    for r in eachrow(M)
        println(join(r))
    end
    println()
end

function part1_(data)
    D = enrich_input(data)
    _k, (r, m, m2) = first(D)
    showmatrix(r)
    showmatrix(m)
    m2
    # find_paths(m)
    G = SimpleWeightedDiGraph()
end

function part1_(data)
    _k, (r, m) = first(data)
    showmatrix(r)
    # doorways(m)
    M = expand_recursive_room(r, data)
    showmatrix(M)
    # TODO: I don't think we can just start at any of them...i mean we can but we need to find the shortest path!
    for s in find_starts(M)
        d = find_path(M, s)
        if !isnothing(d)
            return d
        end
    end
end


### Part 2 ###

function part2(data)
end


### Main ###

function main()
    data = parse_input("data12.txt")
    # data = parse_input("data12.test.txt")
    # println(data)

    # Part 1
    part1_solution = part1(data)
    # @assert part1_solution ==
    println("Part 1: $part1_solution")

    # Part 2
    part2_solution = part2(data)
    # @assert part2_solution ==
    println("Part 2: $part2_solution")
end

main()
