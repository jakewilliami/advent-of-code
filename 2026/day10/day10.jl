# Description: what was the problem; how did I solve it; and (optionally)
# any thoughts on the problem or how I did.
# another one that's simple premise
# path finding in ernest rather than implementing myself
# had to research algorithms and implementations -clanker + other implementations doing heavy lifing, as I haven't really had to implement these algorithms before - similar to day 23 2024 or day 12 2022, i'm not implementing those algorithms myself...  day 16 2024 honourable mention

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
using Hungarian
using AStarSearch


### Parse Input ###

const Index = CartesianIndex{2}

function parse_input(input_file::String)
    # M = readlines_into_char_matrix(input_file)
    S = strip(read(input_file, String))
    # L = strip.(readlines(input_file))
    L = strip.(split(S, "\n\n"))
    return [Parsing._lines_into_matrix(eachsplit(l, '\n')) for l in L]
    # L = get_integers.(L)
    return L
end


### Part 1 ###

# each region consists of paths (.), crystals (#), robots (@), and shelters (S). (Robots are shown in their starting position; each robot starts on a path tile.)
function process_map(M::Matrix{Char})
    P = Set{Index}()
    C = Set{Index}()
    R = Set{Index}()
    S = Set{Index}()

    for i in CartesianIndices(M)
        c = M[i]
        if c == '.'
            push!(P, i)
        elseif c == '#'
            push!(C, i)
        elseif c == '@'
            push!(R, i)
            push!(P, i)
        elseif c == 'S'
            push!(S, i)
            push!(P, i)
        else
            error("unreachable")
        end
    end

    return P, C, R, S
end

# i think this is wrong
function find_path_(P, C, R, S)
    starts = Tuple(sort(collect(R)))
    targets = S

    k = length(starts)

    # can't find a path if too many robots for shelters
    if k > length(targets)
        return nothing
    end

    Q = Queue{Any}()
    visited = Set()

    # Instantiate with all of the start positions, and their respective distances travelled
    # state: positions, distances travelled for each robot
    enqueue!(Q, (starts, ntuple(_ -> 0, k)))
    push!(visited, starts)

    # now find the path
    while !isempty(Q)
        ps, ds = dequeue!(Q)

        # check if we have found a solution
        if all(p ∈ targets for p in ps) && allunique(ps)
            return Dict(zip(starts, ds))
        end

        # otherwise we keep searching.  let's figure out where each robot *can* move first
        choices = []
        for (m, p) in enumerate(ps)
            # each robot can also just stay on the same tile.  for example, the robot might be waiting for another robot to go by before it can go.  we only care about how many times the robot moves, not how many "iterations" it takes
            push!(choices, [p])

            # check where else it can move
            for d in cardinal_directions(2)
                j = p + d
                if j ∈ P # &&  visited check?
                    push!(choices[m], j)
                end
            end
        end

        # enqueue the next permutations of positions the robots can take
        for js in Iterators.product(choices...)
            # special case 1: robots cannot occupy the same space
            if length(unique(js)) < k
                continue
            end

            # special case 2: robots cannot swap spaces head on
            swapped = false
            for i in 1:k, j in i+1:k
                if js[i] == ps[j] && js[j] == ps[i]
                    swapped = true
                    break
                end
            end

            if js ∉ visited
                push!(visited, js)

                # increment distance only for objects that
                ds′ = Tuple(d + (js[i] != ps[i]) for (i, d) in enumerate(ds))
                enqueue!(Q, (js, ds′))
            end
        end
    end

    return nothing

    Q = Queue{Any}()
    visited = Set()
    targets = S
    dists = Dict()

    # instantiate queue with all robots
    for i in R
        # starting position to identify the robot
        sᵢ = i
        enqueue!(Q, (sᵢ, i, 0))
    end

    # now find the paths
    while !isempty(Q)
        sᵢ, i, n = dequeue!(Q)

        for d in cardinal_directions(2)
            j = i + d
            if j ∈ P && (sᵢ, j) ∉ visited
                enqueue!(Q, (sᵢ, j, n + 1))
            end
        end
    end

    return
end

function find_path_bfs(P, C, R, S)
    starts = Tuple(sort(collect(R)))
    targets = S

    k = length(starts)

    # can't find a path if too many robots for shelters
    if k > length(targets)
        return nothing
    end

    Q = Queue{Any}()
    visited = Set()

    # state: robot positions, and number of instructions (overall; we don't need to keep them separate for each robot)
    enqueue!(Q, (starts, 0))
    push!(visited, starts)

    while !isempty(Q)
        ps, n = dequeue!(Q)

        # check if we have found a solution
        if all(p ∈ targets for p in ps) && allunique(ps)
            return n
        end

        for (m, p) in enumerate(ps)
            for d in cardinal_directions(2)
                j = p + d

                # robots can only be on paths or shelters, and can't share a tile
                (j ∈ P && j ∉ ps) || continue

                # copy ps, but robot m has moved to position j
                #
                # we sort them so that permutations of the same set get collapsed into one state, to reduce the search space (smol optimisation)
                js = Tuple(sort(collect(Base.setindex(ps, j, m))))
                if js ∉ visited
                    push!(visited, js)
                    enqueue!(Q, (js, n + 1))
                end
            end
        end
    end

    return nothing
end

function find_path_astar(P, C, R, S)
    starts = Tuple(sort(collect(R)))
    targets = S

    k = length(starts)

    # can't find a path if too many robots for shelters
    if k > length(targets)
        return nothing
    end

    # heuristic: multi-source BFS outwards from every shelter at once, so h[p] is the
    # distance from tile p to its nearest shelter.  each robot needs at least that many
    # moves, so the sum over robots never overestimates (admissible)
    h = Dict{Index, Int}()
    HQ = Queue{Index}()
    for s in targets
        h[s] = 0
        enqueue!(HQ, s)
    end
    while !isempty(HQ)
        p = dequeue!(HQ)
        for d in cardinal_directions(2)
            j = p + d
            if j ∈ P && !haskey(h, j)
                h[j] = h[p] + 1
                enqueue!(HQ, j)
            end
        end
    end
    heuristic(ps) = sum(get(h, p, 10^6) for p in ps)

    Q = PriorityQueue{Any, Int}()
    best = Dict{Any, Int}()

    # state: robot positions, and number of instructions (overall; we don't need to keep them separate for each robot)
    enqueue!(Q, (starts, 0) => heuristic(starts))
    best[starts] = 0

    while !isempty(Q)
        ps, n = dequeue!(Q)

        # skip stale entries (we've since found a cheaper way to reach this state)
        n > best[ps] && continue

        # check if we have found a solution
        if all(p ∈ targets for p in ps) && allunique(ps)
            return n
        end

        for (m, p) in enumerate(ps)
            for d in cardinal_directions(2)
                j = p + d

                # robots can only be on paths or shelters, and can't share a tile
                (j ∈ P && j ∉ ps) || continue

                # copy ps, but robot m has moved to position j
                #
                # we sort them so that permutations of the same set get collapsed into one state, to reduce the search space (smol optimisation)
                js = Tuple(sort(collect(Base.setindex(ps, j, m))))
                if n + 1 < get(best, js, typemax(Int))
                    best[js] = n + 1
                    enqueue!(Q, (js, n + 1) => n + 1 + heuristic(js))
                end
            end
        end
    end

    return nothing
end

function find_path(P, C, R, S)
    robots = sort(collect(R))
    shelters = sort(collect(S))
    k, m = length(robots), length(shelters)

    # can't find a path if too many robots for shelters
    k > m && return nothing

    # one vertex per walkable tile (paths, robot starts and shelters are all in P)
    tiles = sort(collect(P))
    id = Dict(t => i for (i, t) in enumerate(tiles))

    g = SimpleGraph(length(tiles))
    for t in tiles, d in (CartesianIndex(1, 0), CartesianIndex(0, 1))
        j = t + d
        haskey(id, j) && add_edge!(g, id[t], id[j])
    end

    # D[i, j] = fewest moves for robot i to reach shelter j
    INF = 10^6
    D = zeros(Int, k, m)
    for (i, r) in enumerate(robots)
        dist = gdistances(g, id[r])  # BFS from this robot (typemax if unreachable)
        for (j, s) in enumerate(shelters)
            d = dist[id[s]]
            D[i, j] = d == typemax(d) ? INF : d
        end
    end

    # cheapest way to give every robot its own shelter
    # (permutations(1:m, k) = every ordered choice of k distinct shelters)
    # return minimum(sum(D[i, p[i]] for i in 1:k) for p in permutations(1:m, k))

    # https://en.wikipedia.org/wiki/Hungarian_algorithm
    assignment, total_cost = hungarian(D)
    return hungarian(D)[2]
end

function part1(data)
    M = data[1]
    P, C, R, S = process_map(M)
    # this doesn't produce the right answer
    # prod(values(find_path(P, C, R, S)))
    # find_path(P, C, R, S)
    r = 1
    for (i, M) in enumerate(data)
        println("$i/$(length(data))")
        r *= find_path(process_map(M)...)
    end
    return r
    prod(find_path(process_map(M)...) for M in data)
    # prod(sum(values(find_path(process_map(M)...))) for M in data)
end

### Part 2 ###

# apply one broadcast instruction d to every robot
function broadcast_step(ps, d, P)
    # move robots furthest along d first, so a robot can step into the tile
    # that the robot ahead of it just vacated (they move as a "train")
    order = sortperm(collect(ps), by = p -> -sum(Tuple(p) .* Tuple(d)))
    occ = Set(ps)
    new = collect(ps)
    for m in order
        p = new[m]
        j = p + d
        if j ∈ P && j ∉ occ
            delete!(occ, p)
            push!(occ, j)
            new[m] = j
        end
    end
    # sort so permutations of the same set of positions collapse into one state
    return Tuple(sort(new))
end

# tood slow bfs
function find_path_broadcast_bfs(P, C, R, S)
    starts = Tuple(sort(collect(R)))
    length(starts) > length(S) && return nothing

    Q = Queue{Any}()
    visited = Set{Any}([starts])
    enqueue!(Q, (starts, 0))

    while !isempty(Q)
        ps, n = dequeue!(Q)

        # robots can't share tiles, so all-on-shelters means each has its own
        all(p ∈ S for p in ps) && return n

        for d in cardinal_directions(2)
            js = broadcast_step(ps, d, P)
            if js ∉ visited
                push!(visited, js)
                enqueue!(Q, (js, n + 1))
            end
        end
    end

    return nothing
end

function find_path_broadcast_astar(P, C, R, S)
    # number walkable tiles row-major
    tiles = sort(collect(P), by = t -> (t[1], t[2]))
    n = length(tiles)
    id = Dict(t => Int32(i) for (i, t) in enumerate(tiles))

    dirs = collect(cardinal_directions(2))
    nxt = [get(id, tiles[i] + d, Int32(0)) for d in dirs, i in 1:n]
    isshelter = BitVector(t ∈ S for t in tiles)

    starts = sort!(Int32[id[r] for r in R])
    k = length(starts)
    k > length(S) && return nothing

    # heuristic table: multi-source BFS from every shelter, so h[p] is the distance
    # from tile p to its nearest shelter
    INF = typemax(Int32)
    h = fill(INF, n)
    bfs = Int32[]
    for i in 1:n
        if isshelter[i]
            h[i] = 0
            push!(bfs, Int32(i))
        end
    end
    head = 1
    while head <= length(bfs)
        p = bfs[head]; head += 1
        for di in eachindex(dirs)
            j = nxt[di, p]
            if j != 0 && h[j] == INF
                h[j] = h[p] + 1
                push!(bfs, j)
            end
        end
    end

    # Every instruction moves each robot at most one tile, so the robot furthest from
    # any shelter needs at least that many more instructions.  This is admissible, and
    # consistent (each step changes the max by at most 1, and costs 1)
    function heuristic(ps)
        m = Int32(0)
        for p in ps
            m = max(m, h[p])
        end
        return m
    end

    h0 = heuristic(starts)
    h0 == INF && return nothing

    # bucket queue: buckets[f + 1] holds (state, g) with f = g + h(state).  f values are
    # small integers and never decrease, so this replaces a PriorityQueue
    buckets = [Tuple{Vector{Int32}, Int32}[] for _ in 1:(h0 + 1)]
    function push_state!(s, g, f)
        while length(buckets) < f + 1
            push!(buckets, Tuple{Vector{Int32}, Int32}[])
        end
        push!(buckets[f + 1], (s, g))
    end

    best = Dict{Vector{Int32}, Int32}(starts => 0)
    push_state!(starts, Int32(0), h0)

    occ = falses(n)
    new = similar(starts)

    f = 0
    while f + 1 <= length(buckets)
        bucket = buckets[f + 1]
        while !isempty(bucket)
            ps, g = pop!(bucket)

            # skip stale entries (we've since found a cheaper way to reach this state)
            g > best[ps] && continue

            hp = heuristic(ps)
            # h == 0 means every robot is on a shelter (and robots can't share tiles)
            hp == 0 && return Int(g)

            for (di, d) in enumerate(dirs)
                copyto!(new, ps)
                for p in ps
                    occ[p] = true
                end

                # robots furthest along d move first, so a robot can follow the one ahead
                order = d[1] + d[2] > 0 ? (k:-1:1) : (1:k)
                for m in order
                    p = new[m]
                    j = nxt[di, p]
                    if j != 0 && !occ[j]
                        occ[p] = false
                        occ[j] = true
                        new[m] = j
                    end
                end

                for p in new
                    occ[p] = false
                end
                sort!(new)

                g′ = g + Int32(1)
                if g′ < get(best, new, INF)
                    hn = heuristic(new)
                    hn == INF && continue  # some robot can never reach a shelter
                    s = copy(new)
                    best[s] = g′
                    push_state!(s, g′, Int(g′) + Int(hn))
                end
            end
        end
        f += 1
    end

    return nothing
end

function find_path_broadcast_(P, C, R, S)
    # number walkable tiles row-major
    tiles = sort(collect(P), by = t -> (t[1], t[2]))
    n = length(tiles)
    id = Dict(t => Int32(i) for (i, t) in enumerate(tiles))

    dirs = collect(cardinal_directions(2))
    # nxt[di, i] = tile reached from tile i going in direction di (0 if wall)
    nxt = [get(id, tiles[i] + d, Int32(0)) for d in dirs, i in 1:n]
    isshelter = BitVector(t ∈ S for t in tiles)

    starts = sort!(Int32[id[r] for r in R])
    k = length(starts)
    k > length(S) && return nothing

    # one vertex per walkable tile; edges wherever a move is possible
    g = SimpleGraph(n)
    for i in 1:n, di in eachindex(dirs)
        j = nxt[di, i]
        j != 0 && add_edge!(g, i, Int(j))  # duplicate edges are ignored
    end

    # h[p] = distance from tile p to its nearest shelter (multi-source BFS)
    INF = typemax(Int32)
    dist = gdistances(g, findall(isshelter))
    h = Int32[d == typemax(d) ? INF : Int32(d) for d in dist]

    # Every instruction moves each robot at most one tile, so the robot furthest from
    # any shelter needs at least that many more instructions.  This is admissible, and
    # consistent (each step changes the max by at most 1, and costs 1)
    function heuristic(ps)
        m = Int32(0)
        for p in ps
            m = max(m, h[p])
        end
        return m
    end

    h0 = heuristic(starts)
    h0 == INF && return nothing

    # bucket queue: buckets[f + 1] holds (state, g) with f = g + h(state).  f values are
    # small integers and never decrease, so this replaces a PriorityQueue
    buckets = [Tuple{Vector{Int32}, Int32}[] for _ in 1:(h0 + 1)]
    function push_state!(s, g, f)
        while length(buckets) < f + 1
            push!(buckets, Tuple{Vector{Int32}, Int32}[])
        end
        push!(buckets[f + 1], (s, g))
    end

    best = Dict{Vector{Int32}, Int32}(starts => 0)
    push_state!(starts, Int32(0), h0)

    occ = falses(n)
    new = similar(starts)

    f = 0
    while f + 1 <= length(buckets)
        bucket = buckets[f + 1]
        while !isempty(bucket)
            ps, g = pop!(bucket)

            # skip stale entries (we've since found a cheaper way to reach this state)
            g > best[ps] && continue

            hp = heuristic(ps)
            # h == 0 means every robot is on a shelter (and robots can't share tiles)
            hp == 0 && return Int(g)

            for (di, d) in enumerate(dirs)
                copyto!(new, ps)
                for p in ps
                    occ[p] = true
                end

                # robots furthest along d move first, so a robot can follow the one ahead
                order = d[1] + d[2] > 0 ? (k:-1:1) : (1:k)
                for m in order
                    p = new[m]
                    j = nxt[di, p]
                    if j != 0 && !occ[j]
                        occ[p] = false
                        occ[j] = true
                        new[m] = j
                    end
                end

                for p in new
                    occ[p] = false
                end
                sort!(new)

                g′ = g + Int32(1)
                if g′ < get(best, new, INF)
                    hn = heuristic(new)
                    hn == INF && continue  # some robot can never reach a shelter
                    s = copy(new)
                    best[s] = g′
                    push_state!(s, g′, Int(g′) + Int(hn))
                end
            end
        end
        f += 1
    end

    return nothing
end

function find_path_broadcast(P, C, R, S)
    starts = Tuple(sort(collect(R)))
    length(starts) > length(S) && return nothing

    # h[p] = distance from tile p to its nearest shelter (multi-source BFS)
    h = Dict{Index, Int}(s => 0 for s in S)
    HQ = Queue{Index}()
    foreach(s -> enqueue!(HQ, s), S)
    while !isempty(HQ)
        p = dequeue!(HQ)
        for d in cardinal_directions(2)
            j = p + d
            if j ∈ P && !haskey(h, j)
                h[j] = h[p] + 1
                enqueue!(HQ, j)
            end
        end
    end

    # apply one broadcast instruction d to every robot.  robots furthest along d
    # move first, so a robot can follow the one ahead of it
    function step(ps, d)
        occ = Set(ps)
        new = collect(ps)
        for m in sortperm(new, by = p -> -(p[1] * d[1] + p[2] * d[2]))
            j = new[m] + d
            if j ∈ P && j ∉ occ
                delete!(occ, new[m])
                push!(occ, j)
                new[m] = j
            end
        end
        return Tuple(sort(new))  # sorted, so permutations collapse into one state
    end

    neighbours(ps) = unique(step(ps, d) for d in cardinal_directions(2))
    heuristic(ps, _) = maximum(get(h, p, 10^6) for p in ps)
    isgoal(ps, _) = all(p ∈ S for p in ps)

    # there's no single goal state, so the goal argument is a dummy
    res = astar(neighbours, starts, nothing; heuristic, isgoal)
    return res.status == :success ? res.cost : nothing
end

function part2(data)
    r = 1
    for (i, M) in enumerate(data)
        r *= find_path_broadcast(process_map(M)...)
        println("$i/$(length(data))")
    end
    return r
    prod(find_path_broadcast(process_map(M)...) for M in data)
end


### Main ###

function main()
    data = parse_input("data10.txt")
    # data = parse_input("data10.test.txt")
    # println(data)

    # Part 1
    @time part1_solution = part1(data)
    # @assert part1_solution == 48384
    @assert part1_solution == 36759011328
    println("Part 1: $part1_solution")

    # Part 2
    @time part2_solution = part2(data)
    @assert part2_solution == 787802400
    println("Part 2: $part2_solution")
end

main()
