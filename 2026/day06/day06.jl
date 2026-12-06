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

const Index = CartesianIndex{2}


### Parse Input ###

function parse_input(input_file::String)
    # M = readlines_into_char_matrix(input_file)
    # S = strip(read(input_file, String))
    # this also needs to be a set because (1, 2) is the same as (2, 1)
    L = Set()
    for line in strip.(readlines(input_file))
        a, B = split(line, '-')
        a = parse(Int, a)
        B = parse.(Int, split(B, ','))
        for b in B
            # set because unordered
            conn = Set((a, b))
            push!(L, conn)
        end
    end
    return L

    L = strip.(readlines(input_file))
    L = []
    for line in strip.(readlines(input_file))
        A = split(line, ',')
        a, b = parse.(Int, split(A[1], '-'))
        L′ = []
        rng = a:b
        if length(A) > 1
            push!(L′, (rng, parse.(Int, A[2:end])))
        else
            push!(L′, (rng, []))
        end
        push!(L, L′)
        #=L′ = []
        for a in A
            if contains(a, '-')
                x, y = parse.(Int, split(a, '-'))
                push!(L′, x:y)
            else
                push!(L′, parse(Int, a))
            end
        end
        push!(L, L′)=#
    end
    return L
    L = [split(s,',') for s in L]
    L = [(Tuple(parse.(Int, split(a, '-'))), parse(Int, b)) for (a, b) in L]
    # L = get_integers.(L)
    return L
end


### Part 1 ###

function buildcountmap(conns)
    D = OrderedDict()
    for (a, b) in conns
        D[a] = get(D, a, 0) + 1
        D[b] = get(D, b, 0) + 1
    end
    D = sort(D, byvalue=true, rev=true)
    A = collect(D)
    # only four corners
    # @assert all(==(2), last.(A[1:4])) && !all(==(2), last.(A[5:end]))
    D
end

function _findmaxconn(conns)
    D = buildcountmap(conns)
    D = sort(D, byvalue=true, rev=true)
    first(first(D))
end

# i think you find the one that has four connections, then?  Because that implies it's in the middle?
# no heaps of them have four connections...  what does it mean for a light to be in the middle then??
# ahh, maybe we do actually have to construct the grid.  Start from the corners and figure out what goes in the middle?  corners have two connections each
function _findmaxconn(conns)
    D = buildcountmap(conns)
    A = collect(D)
    corners = []
    while last(last(A)) == 2
        k, _ = pop!(A)
        push!(corners, k)
    end
    sides = []
    while last(last(A)) == 3
        k, _ = pop!(A)
        push!(sides, k)
    end
    # corners = [k for (k, v) in A if v == 2]
    # sides = [k for (k, v) in A if v == 3]
    sidelen = length(sides) ÷ 4  # TODO: double check this is right?
    halfsidelen = (sidelen + 1) ÷ 2
    G = Dict()
    centre = 𝟘(2)
    # it's a square so all sides the same?
    top_left = centre + (halfsidelen*INDEX_UP) + (halfsidelen*INDEX_LEFT)
    top_right = centre + (halfsidelen*INDEX_UP) + (halfsidelen*INDEX_RIGHT)
    bottom_left = centre + (halfsidelen*INDEX_DOWN) + (halfsidelen*INDEX_LEFT)
    bottom_right = centre + (halfsidelen*INDEX_DOWN) + (halfsidelen*INDEX_RIGHT)

    # TODO: we don't actually know which corner goes where, do we?
    G[corners[1]] = top_left
    G[corners[2]] = top_right
    G[corners[3]] = bottom_left
    G[corners[4]] = bottom_right

    Q = []

    while !isempty(A)
        k, _ = pop!(A)

    end
end

function get_connections(conns, x)
    C = Set()
    for (a, b) in conns
        a == x && push!(C, b)
        b == x && push!(C, a)
    end
    return C
end

function findmaxconn(conns)
    Q, seen = Queue{Any}(), Set()
    D = buildcountmap(conns)
    A = collect(D)

    # instantiate queue with corners
    while last(last(A)) == 2
        k, _ = pop!(A)
        push!(Q, k)
        # push!(seen, k)
    end

    # now search until we're at the middle i guess?
    most_recent = nothing
    while !isempty(Q)
        k = popfirst!(Q)
        # push!(seen, k)
        most_recent = k
        # TODO: this would be cheaper if any connection had a graph to map all other connections it goes to
        for c in get_connections(conns, k)
            s = Set((c, k))
            if s ∉ seen
                # most_recent = s
                push!(Q, c)
                push!(seen, s)
            end
        end
    end

    most_recent
end



# not 900
# not 525
function part1(data)
    # wow somehow that got the right answer.  good, i guess
    findmaxconn(data)
end


### Part 2 ###



# OPTION1: construct grid rand then rotate, as the problem suggests
function construct_grid(conns, known, target)
    adj = Dict{Int, Vector{Int}}()
    for (a, b) in conns
        push!(get!(adj, a, Int[]), b)
        push!(get!(adj, b, Int[]), a)
    end

    # BFS distance from `start` to every light
    function all_distances(start)
        dist = Dict(start => 0)
        Q = Queue{Any}()
        push!(Q, start)
        while !isempty(Q)
            k = popfirst!(Q)
            for n in adj[k]
                if !haskey(dist, n)
                    dist[n] = dist[k] + 1
                    push!(Q, n)
                end
            end
        end
        dist
    end

    # Pick any corner as A.  The corners at distance N-1 from it are its
    # neighbours along a side (the opposite corner is 2(N-1) away).
    N = isqrt(length(adj))
    corners = [k for (k, v) in adj if length(v) == 2]
    A = first(corners)
    dA = all_distances(A)
    B = first(c for c in corners if dA[c] == N - 1)
    dB = all_distances(B)

    # Position of each light in our own arbitrary (row, col) frame
    local_pos(id) = ((dA[id] + dB[id] - (N - 1)) ÷ 2, (dA[id] - dB[id] + (N - 1)) ÷ 2)

    #=# Our frame is the real grid under rotation/reflection plus a shift
    transforms = [
        (a, b) -> ( a,  b), (a, b) -> (-b,  a),
        (a, b) -> (-a, -b), (a, b) -> ( b, -a),
        (a, b) -> ( a, -b), (a, b) -> (-a,  b),
        (a, b) -> ( b,  a), (a, b) -> (-b, -a),
    ]

    for T in transforms
        p(id) = T(local_pos(id)...)
        shift = Tuple(known[1]) .- p(1)
        place(id) = p(id) .+ shift
        if place(2) == Tuple(known[2]) && place(3) == Tuple(known[3])
            return Index(place(target)...)
        end
    end
    error("no transform matched")=#

    # Our (r, c) frame is the real grid flipped/swapped/shifted, so try each
    # combination until lights 1, 2 and 3 all land on their known coordinates
    for swap in (false, true), sx in (1, -1), sy in (1, -1)
        function place(id)
            r, c = local_pos(id)
            swap && ((r, c) = (c, r))
            (sx * r, sy * c)
        end
        shift = Tuple(known[1]) .- place(1)
        if all(i -> place(i) .+ shift == Tuple(known[i]), (2, 3))
            return Index(place(target) .+ shift...)
        end
    end
    error("no orientation matched")
end


# OPTION2: triangulate from distance and then do horrible disambiguation step
function _construct_grid(conns, known, target)
    G = Dict()

    function find_distance(conns, start, target)
        Q, seen = Queue{Any}(), Set()
        push!(Q, (start, 0))

        while !isempty(Q)
            k, d = popfirst!(Q)

            if k == target
                return d
            end

            if k ∈ seen
                continue
            end
            push!(seen, k)

            for k′ in get_connections(conns, k)
                push!(Q, (k′, d + 1))
            end
        end

        error("idk man")
    end
    # return [find_distance(conns, k, 7) for (k, v) in known]

    function mdist(a, b)
        a, b = Tuple(a), Tuple(b)
        abs(a[1] - b[1]) + abs(a[2] - b[2])
    end

    # Calculate the distance to the target from each of the known positions, using BFS
    d = Dict(k => find_distance(conns, k, target) for k in keys(known))

    # "triangulate" the position of the target
    # To do this, we can construct a ring of points around the first known index
    # at the distance that the target is to this known index.  One of these points in
    # the ring MUST be the target.  To disambiguate, we can just find the point in the
    # ring that has the other two correct distances from the other known values
    # (and hope there is only one)
    x1, y1 = Tuple(known[1])
    ring = Set()

    # To build the "ring", it's actually a diamond around the known point at the centre
    # of the ring.  Ony point on it is some number of steps left or right (dx) plus some
    # number of steps up or down, and they must add to the distance.  So we go through
    # every possible dx, and whatever the remainder from the distance (r) is how far we
    # have to go up or down.  This gives us two points for each dx: one above and one
    # below.  NOTE: when r is 0, they are the same, but no duplicates are added as the
    # ring is a Set.
    for dx in -d[1]:d[1]
        r = d[1] - abs(dx)
        push!(ring, Index(x1 + dx, y1 + r))
        push!(ring, Index(x1 + dx, y1 - r))
    end

    # Keep only those also at the right distance from lights 2 and 3
    candidates = []
    for p in ring
        if mdist(p, known[2]) == d[2] && mdist(p, known[3]) == d[3]
            push!(candidates, p)
        end
    end

    # TODO: if we had to, how would we disambiguate between candidates?
    # @assert length(candidates) == 1
    # return only(candidates)

    # In my input, it seems that distance isn't enough to pin down the target coordinate.
    # We need to find another point that helps pin down the answer.
    #
    # TODO: are we really sure this is the best solution?  maybe we should go back to
    # the previous one I was trying and after constructing the grid row by row we could
    # transform it to make it match...  Not happy with this implementation
    #
    # We need a light whose
    # distance changes as we slide along that diagonal.  The corners of the grid
    # are exactly that: for the top-left corner, the distance to any light is just
    # (x + y) of the light minus (x + y) of the corner.  So the difference between
    # the target's distance and light 1's distance gives us the difference in
    # their x + y, and we already know light 1's x + y.
    if length(candidates) > 1
        # Build adjacency once so the extra BFSs are quick
        adj = Dict{Int, Vector{Int}}()
        for (a, b) in conns
            push!(get!(adj, a, Int[]), b)
            push!(get!(adj, b, Int[]), a)
        end

        # BFS from one light to get the distance to every other light
        function all_distances(start)
            dist = Dict(start => 0)
            Q = Queue{Any}()
            push!(Q, start)
            while !isempty(Q)
                k = popfirst!(Q)
                for n in adj[k]
                    if !haskey(dist, n)
                        dist[n] = dist[k] + 1
                        push!(Q, n)
                    end
                end
            end
            dist
        end

        ksum(i) = sum(Tuple(known[i]))
        s2 = ksum(2) - ksum(1)
        s3 = ksum(3) - ksum(1)

        # We don't know which corner is which.  Only the two corners on the
        # "x + y" diagonal are useful, and we can spot them because their
        # distances to lights 2 and 3 (relative to light 1) match the difference
        # in x + y.  If the sign is flipped, it's the opposite corner.
        target_sum = nothing
        for c in [k for (k, v) in adj if length(v) == 2]
            dc = all_distances(c)
            e2 = dc[2] - dc[1]
            e3 = dc[3] - dc[1]
            et = dc[target] - dc[1]
            if e2 == s2 && e3 == s3
                target_sum = ksum(1) + et
                break
            elseif e2 == -s2 && e3 == -s3
                target_sum = ksum(1) - et
                break
            end
        end
        @assert !isnothing(target_sum)

        # Now only one point on the diagonal has the right x + y
        candidates = [p for p in candidates if sum(Tuple(p)) == target_sum]
    end

    @assert length(candidates) == 1
    return only(candidates)



    return G



    # First, start building the grid by selecting an arbitrary corner
    # Let's say that it's the top left corner
    D = buildcountmap(conns)
    c1, n1 = last(collect(D))
    # println(c1, " ", n1)
    @assert n1 == 2
    G[c1] = 𝟘(2)

    # And now let's start filling in what we know about the relationship
    x1, x2 = get_connections(conns, c1)
    # G[x1] = G[c1] + INDEX_RIGHT
    # G[x2] = G[c1] + INDEX_BELOW

    # Now let's try to fill out the rest of the grid with this starting point
    # We should do this row by row so that we have an understanding of orientation
    row = [c1, x1]
    while true
        prev, cur = row[end-1], row[end]
        if D[cur] == 2
            # then we have reached the other corner
            break
        end

        nxt = nothing
        for n in get_connections(conns, cur)
            if n != prev && D[n] <= 3
                nxt = n
                break
            end
        end
        @assert !isnothing(nxt)
        push!(row, nxt)
    end

    # Add this row to the graph
    for (i, k) in enumerate(row)
        G[k] = G[row[1]] + INDEX_RIGHT * (i - 1)
    end

    # each row's unplaced neighbours form the next row
    while true
        # Before anything else, we need to check that we haven't finished already!
        # When we get to the bottom row, every light in the grid should have an
        # unplaced neighbour
        b1 = false
        for k in row
            b2 = false
            for n in get_connections(conns, k)
                if !haskey(G, n)
                    b2 = true
                end
            end
            b2 && (b1 = true)
        end
        b1 || break

        # Now we can compute the next row
        next_row = []
        for k in row
            nxt = nothing
            for n in get_connections(conns, k)
                if !haskey(G, n)
                    nxt = n
                    break
                end
            end
            push!(next_row, nxt)
        end

        # Now add this next row to the graphm and repeat
        for (i, k) in enumerate(next_row)
            G[k] = G[row[1]] + INDEX_RIGHT * (i - 1) + INDEX_DOWN
        end
        row = next_row
    end


    # Ugh, but now I need to figure out the correct orientation and offset
    for r in cartesian_directions(2)  # I don't think this is the right transformation
        p(id) = G[id] * r
        t1 = known[1] - p(1)
        place(id) = p(id) + t1
        if place(2) == known[2] && place(3) == known[3]
            return place(target), G
        end
    end

    error("could not find")



    Q = Queue{Any}()
    push!(Q, x1)
    push!(Q, x2)

    while !isempty(Q)
        k = popfirst!(Q)
        # TODO?

        for k′ in get_connections(conns, k)
            if !haskey(G, k′)
                # TODO?
            end
        end
    end

    return G



    # Start with 1, 2, and 3
    merge!(G, known)

    # TODO: can we change this to rotate the matrix?
    δ = 𝟘(2)

    # Instantiate queue with known connections; build outwards from there
    Q, seen = Queue{Any}(), Set()
    for (k, i) in known
        push!(Q, (k, i))
    end

    # Now go through conns and create graph
    while !isempty(Q)
        (k, i) = popfirst!(Q)

        # For this ID (k), look through known connections and build out a graph from there
        # TODO: as above, this would be easier if it were O(1)
        for k′ in get_connections(conns, k)
            # TODO: but how do we do this if we don't know what direction to offset k′??
        end
    end

    return G
end

# oh god, my initial instinct for part 2 actually needs to be implemented...
# at least there is a bit more information
function part2(data)
    test = false
    if test
        known = Dict(1 => Index(11, 20), 2 => Index(10, 22), 3 => Index(12, 20))
        construct_grid(data, known, 7)
    else
        known = Dict(1 => Index(47, 30), 2 => Index(29, 59), 3 => Index(56, 35))
        construct_grid(data, known, 2026)
    end
    # G[7]
    # G[2026]
end


### Main ###

function main()
    data = parse_input("data06.txt")
    # data = parse_input("data06.test.txt")
    # println(data)

    # Part 1
    part1_solution = part1(data)
    @assert part1_solution == 1347
    println("Part 1: $part1_solution")

    # Part 2
    part2_solution = part2(data)
    @assert part2_solution == Index(33, 41)
    println("Part 2: $part2_solution")
end

main()
