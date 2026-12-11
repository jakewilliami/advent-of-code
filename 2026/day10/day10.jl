# We are given multiple grids, but the grids are distinct and don't really complicate
# the problem.  Each grid essentially represents a maze.  There are multiple robots in
# their respective starting positions, and they need to get to the shelters.
#
# Part 1 of the problem asked us to find the minimum path for all robots to get to different
# shelters.  This was interesting to me because over the years doing AOC I have become
# familiar with BFS, but I still haven't had to use many other "clever" path finding
# algorithms.  This one is interesting because there are multiple starts, multiple
# targets, and robots can't interact with each other (so each robot is kind of aware of
# where the others should be).  To solve this, we construct the graph, and for each robot
# we find the shortest path to every shelter.  Then, we solve using the Hungarian algorithm
# to solve the famous assignment problem (finding the cheapest way to pair "workers" (robots)
# with jobs (shelters), given the cost of every pairing (how far it has to travel)).
#
# Part 2 was essentially the same, but told us that we couldn't control each robot individ-
# ually, we had to broadcast the same instruction to all of them, and find the solution
# given this constraint.  The way we do this is we track the state of all robot positions,
# and the neighbours function applies each of the four directions to the whole group of
# robots, giving up to 4 new states.  Then, the A* algorithm does the work until we have
# reached our goal.
#
# I quite enjoyed today's problem because the premise is very simple.  However, I didn't
# implement the Hungarian algorithm or A* algorithm; I used packages to simplify the logic.
# Arguably, implementing these algorithms would have been better for my edification, but
# I didn't really want to.  I'm not sure if that's considered cheating.
#
# Honourable mentions for path finding and graphs:
#   - 2022, day 12
#   - 2024, day 23
#   - 2024, day 16


using AdventOfCode.Parsing, AdventOfCode.Multidimensional
using LinearAlgebra
using DataStructures
using Graphs
using Hungarian
using AStarSearch


### Parse Input ###

const Index = CartesianIndex{2}

struct Map
    data::Matrix{Char}
    paths::Set{Index}
    _blocked::Set{Index}
    starts::Set{Index}
    targets::Set{Index}

    function Map(
        data::Matrix{Char},
        paths::Set{Index},
        blocked::Set{Index},
        starts::Set{Index},
        targets::Set{Index},
    )
        # The problem doesn't work if there are too many robots for shelters
        @assert length(starts) >= length(targets)
        new(data, paths, blocked, starts, targets)
    end
end

# Each region consists of paths (.), crystals (#), robots (@), and shelters (S).
# (Robots are shown in their starting position; each robot starts on a path tile.)
function _push_to_map_set!(M::Map, i::Index)
    c = M.data[i]

    if c == '.'
        push!(M.paths, i)
    elseif c == '#'
        # NOTE: we don't really care where the robots can't go, because there are
        # technically infinitely many positions they can't go (ℝ ∖ M.paths).  However,
        # for completeness, we record these anyway.
        push!(M._blocked, i)
    elseif c == '@'
        push!(M.starts, i)
    elseif c == 'S'
        push!(M.targets, i)
    else
        error("unhandled map tile '$c'")
    end

    return M
end

# Construct Map object from input matrix.  This populates the map's sets
function Map(M₀::Matrix{Char})
    M = Map(M₀, Set{Index}(), Set{Index}(), Set{Index}(), Set{Index}())

    for i in CartesianIndices(M₀)
        _push_to_map_set!(M, i)
    end

    # Everywhere there is a robot and a shelter is a valid path spot (i.e., a robot can
    # go there)
    union!(M.paths, M.starts)
    union!(M.paths, M.targets)

    return M
end

function parse_input(input_file::String)
    S = strip(read(input_file, String))

    # Multiple character grids separated into new lines
    L = strip.(split(S, "\n\n"))
    return Map[Map(Parsing._lines_into_matrix(split(m, '\n'))) for m in L]
end


### Part 1 ###

function make_graph(M::Map)
    # We give each node/vertex an ID
    tiles = sort(collect(M.paths))
    ids = Dict{Index, Int}(t => i for (i, t) in enumerate(tiles))

    # Construct the graph
    G = SimpleGraph(length(tiles))
    for t in tiles, d in (INDEX_DOWN, INDEX_RIGHT)
        j = t + d
        haskey(ids, j) && add_edge!(G, ids[t], ids[j])
    end

    return G, ids
end

function find_path(M::Map)
    robots = sort(collect(M.starts))
    shelters = sort(collect(M.targets))

    # Construct the graph
    G, ids = make_graph(M)

    # D[i, j] stores the shortest number of moves for robot i to reach shelter j
    D = zeros(Int, length(robots), length(shelters))
    for (i, r) in enumerate(robots)
        # BFS from this robot to find distances
        # https://juliagraphs.org/Graphs.jl/v1.15.0/algorithms/traversals/#Graphs.gdistances-Union{Tuple{T},%20Tuple{AbstractGraph{T},%20Any}}%20where%20T
        dist = gdistances(G, ids[r])
        for (j, s) in enumerate(shelters)
            d = dist[ids[s]]
            D[i, j] = d
        end
    end

    # Cheapest way to give every robot its own shelter
    # https://en.wikipedia.org/wiki/Hungarian_algorithm
    # https://github.com/Gnimuc/Hungarian.jl
    _assignment, total_cost = hungarian(D)
    return total_cost
end

part1(data::Vector{Map}) =
    prod(find_path(M) for M in data)


### Part 2 ###

# Dot product of indices (pretending they are vectors, because I have free will)
⋅(p::Index, d::Index) = LinearAlgebra.dot(p.I, d.I)

function find_path_broadcast(M::Map)
    starts = Tuple(sort(collect(M.starts)))
    shelters = sort(collect(M.targets))

    # Construct the graph
    G, ids = make_graph(M)
    h = gdistances(G, Int[ids[s] for s in shelters])

    # apply one broadcast instruction d to every robot.  robots furthest along d
    # move first, so a robot can follow the one ahead of it
    function step(ps::NTuple{N, Index}, d::Direction) where {N}
        occ = Set(ps)
        new = collect(ps)

        # Robots can follow each other.  If robot A is to the right of robot B and they
        # all move right, then robot A must move before robot B.  sortperm handles this
        # by ordering the robots from furthest along direction d to closest, so the
        # front of a queue of robots moves first.
        for m in sortperm(new, by = p -> -(p ⋅ d))
            j = new[m] + d
            if j ∈ M.paths && j ∉ occ
                delete!(occ, new[m])
                push!(occ, j)
                new[m] = j
            end
        end

        # sorted, so permutations collapse into one state
        return Tuple(sort(new))
    end

    # The neighbours function is the core of state space generation. It takes a state
    # and returns an iterable of adjacent states:
    neighbours(ps::NTuple{N, Index}) where {N} =
        unique(step(ps, d) for d in cardinal_directions(2))

    # Heuristic guides the search; estimates the remaining cost to the goal.  This is a
    # simple, pre-computed getter
    heuristic(ps::NTuple{N, Index}, _) where {N} =
        maximum(h[ids[p]] for p in ps)

    # We have reached the end of the search if all robots are on the targets (shelters)
    isgoal(ps::NTuple{N, Index}, _) where {N} =
        all(p ∈ M.targets for p in ps)

    # The `goal` argument is nothing because the end state is handled by `isgoal`
    res = astar(neighbours, starts, nothing; heuristic, isgoal)
    @assert res.status == :success
    return res.cost
end

part2(data::Vector{Map}) =
    prod(find_path_broadcast(M) for M in data)


### Main ###

function main()
    data = parse_input("data10.txt")

    # Part 1
    part1_solution = part1(data)
    @assert part1_solution == 36759011328
    println("Part 1: $part1_solution")

    # Part 2
    part2_solution = part2(data)
    @assert part2_solution == 787802400
    println("Part 2: $part2_solution")
end

main()
