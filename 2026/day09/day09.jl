# Description: what was the problem; how did I solve it; and (optionally)
# any thoughts on the problem or how I did.
# christmas party so doing late today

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


### Parse Input ###

const Index = CartesianIndex{2}

function parse_input(input_file::String)
    M = readlines_into_char_matrix(input_file)
    return M
    # S = strip(read(input_file, String))
    # L = strip.(readlines(input_file))
    # L = get_integers.(L)
    return L
end


### Part 1 ###

MAX_CONNECTIONS = 2

OUTGOING = [
    INDEX_LEFT => '-',
    INDEX_RIGHT => '-',
    INDEX_ABOVE => '|',
    INDEX_BELOW => '|',
    INDEX_BELOW => 'F',
    INDEX_RIGHT => 'F',
    INDEX_BELOW => '7',
    INDEX_LEFT => '7',
    INDEX_ABOVE => 'L',
    INDEX_RIGHT => 'L',
    INDEX_ABOVE => 'J',
    INDEX_LEFT => 'J',
]
ACCEPTING = [rot180(d) => c for (d, c) in OUTGOING]
DIRECTIONS = Dict(
    Set((INDEX_LEFT, INDEX_RIGHT)) => '-',
    Set((INDEX_ABOVE, INDEX_BELOW)) => '|',
    Set((INDEX_BELOW, INDEX_RIGHT)) => 'F',
    Set((INDEX_BELOW, INDEX_LEFT)) => '7',
    Set((INDEX_ABOVE, INDEX_RIGHT)) => 'L',
    Set((INDEX_ABOVE, INDEX_LEFT)) => 'J',
)
DIRECTIONS′ = Dict(reverse(p) for p in DIRECTIONS)

function connections(M, i)
    D = Dict()

    # Short return if the character is unroutable
    M[i] == '#' && return D

    accepting = M[i] == '.' ? cardinal_directions(ndims(M)) : DIRECTIONS′[M[i]]

    # Iterate over all directions we can accept from
    for d in accepting
        j = i + d
        hasindex(M, j) || continue
        c = M[j]

        # we are not connected to blank
        c == '.' && continue

        # Looking up, I am a - but i see a |
        # Allowed characters from this direction
        c ∈ (last(p) for p in ACCEPTING if first(p) == d) || continue
        D[d] = c
    end

    D
end

# trivially valid
function Base.isvalid(M, i)
    hasindex(M, i) && M[i] != '#'
end

# TODO: what does it mean for it to be valid in this context?  I think valid means a connection is allowed
# context-aware (i.e., where are you trying to come from)
function Base.isvalid(M, i₀, d)
    # Case 0: the new position is trivially invalid
    i = i₀ + d
    isvalid(M, i) || return false

    # Case 1: the current index already has enough connections
    c = M[i]
    A = connections(M, i)
    @assert length(A) <= 2 (i, A, M)
    length(A) == 2 && return false

    # Case 2: we are trying to go in direction d but the path is blocked
    if c != '.'
        d ∈ DIRECTIONS′[c] || return false
    end

    # Fallthough case: has to be true now?
    return true
end

function valid_directions(M, i)
    A = []
    for d in cardinal_directions(ndims(M))
        j = i + d
        # TODO: is this sufficient?
        if isvalid(M, j) && isvalid(M, i, d)
            push!(A, d)
        end
    end
    return A
end

function valid_adjacencies(M, i)
    D = Dict()
    for d in valid_directions(M, i)
        D[d] = M[i + d]
        # D[M[i]] = d
    end
    return D
end

function infer_tile_(M, i)
    # Only damaged traces need deducing (this also stops you
    # overwriting known tiles and obstructions!)
    M[i] == '.' || return nothing

    forced = Set{Index}()
    possible = Set{Index}()

    for d in cardinal_directions(ndims(M))
        j = i + d
        hasindex(M, j) || continue
        c = M[j]

        if c == '.'
            push!(possible, d)
        elseif c != '#' && rot180(d) ∈ DIRECTIONS′[c]
            push!(forced, d)
            push!(possible, d)
        end
        # otherwise: impossible, ignore
    end

    length(forced) == 2 && return DIRECTIONS[forced]
    length(possible) == 2 && return DIRECTIONS[possible]
    return nothing
end

function infer_tile(M, i)
    M[i] == '.' || return nothing

    C = connections(M, i)
    # @assert length(C) <= 2
    A = Dict(d => c for (d, c) in valid_adjacencies(M, i))  # if c == '.'
    # i == Index(6, 7) && println(A)

    # Case 1: I have two possible adjacencies and I have to choose an answer
    if length(C) == 0 && length(A) == 2
        ds = Set(collect(keys(A)))
        @assert haskey(DIRECTIONS, ds)
        # i == Index(6, 7) && println("HELLO 1 RETURNING $(repr(DIRECTIONS[ds]))")
        return DIRECTIONS[ds]
    end

    # Case 2: there is enough information that you are forced to make a decision
    # e.g.: F.7 (must be -)
    # i == Index(1, 2) && println(A)
    # if length(A) == 2 && all(!=('.'), values(A))
    D = [DIRECTIONS′[c] for (_, c) in A if c != '.']
    # D = Dict(d => DIRECTIONS′[c] for (d, c) in A if c != '.')

    # Keep only the characters consistent with all four neighbour. if only one survives, that must be the answer
    candidates = Char[]
    for (ds, ch) in DIRECTIONS
        ok = true
        for d in cardinal_directions(ndims(M))
            j = i + d
            # is the neighbour in direction d a trace that accepts a connection from my direction?
            pointing = hasindex(M, j) && M[j] ∉ ('.', '#') && rot180(d) ∈ DIRECTIONS′[M[j]]

            if d ∈ ds
                # neighbour must be valid and either undecided or accepting connection from my direction
                if !hasindex(M, j) || M[j] == '#' || !(M[j] == '.' || pointing)
                    ok = false
                    break
                end
            elseif pointing
                # I don't have an outgoing connection in this direction by a neighbour accepts one from this direction
                ok = false
                break
            end
        end
        ok && push!(candidates, ch)
    end

    length(candidates) == 1 && return only(candidates)
    return nothing


    # TODO: is this right?  it's hard to figure out the logic for checking this step
    if length(D) == 2
        # TODO: somehow I need to make this contextual, so if I am above 7 I am not allowing the connection just because 7 accepts one below
        ds1, ds2 = D
        ds1, ds2 = rot180.(ds1), rot180.(ds2)

        # essentially, for every character this could be, check that this would work in line with our currently accepting directions
        for ((d1′, d2′), ch) in DIRECTIONS
            if (d1′ ∈ ds1 && d2′ ∈ ds2) || (d2′ ∈ ds1 && d2′ ∈ ds2)
                return ch
            end
        end
    end


    if length(D) == 2
        for d1 in keys(D)
            for d2 in keys(D)
                d1 == d2 && continue
                s = Set((d1, d2))
                if DIRECTIONS[s] ∈ values(A)
                    return DIRECTIONS[s]
                end
            end
        end
    end
    return nothing


    if length(D) == 2
        ds1, ds2 = D

        for d1 in ds1
            for d2 in ds2
                if d1 == rot180(d2) # && d1 ∈
                    @assert d2 == rot180(d1)
                    # i == Index(6, 7) && println("HELLO 2 RETURNING $(repr(DIRECTIONS[Set((d1, d2))])) ($(repr(d1)), $(repr(d2))) $(D)")
                    return DIRECTIONS[Set((d1, d2))]
                end
            end
        end

        # for i in 1:2
            # println(D)
            # d1, d2 = (d[i] for d in D)
            # if d1 == rot180(d2)
                # @assert d2 == rot180(d1)
                # return DIRECTIONS[Set((d1, d2))]
            # end
        # end
    end

    return nothing
end

function infer_tiles!(M)
    D = Dict()

    for i in CartesianIndices(M)
        c = infer_tile(M, i)
        if !isnothing(c)
            D[i] = c
        end
    end

    for (i, c) in D
        M[i] = c
    end

    return M
end

function infer!(M, seeds = CartesianIndices(M))
    Q = Queue{Index}()
    for i in seeds
        enqueue!(Q, i)
    end
    while !isempty(Q)
        i = dequeue!(Q)
        hasindex(M, i) || continue
        c = infer_tile(M, i)
        isnothing(c) && continue
        M[i] = c
        for d in cardinal_directions(ndims(M))
            enqueue!(Q, i + d)
        end
    end
    return M, 0
end

function infer!_(M)
    M′ = deepcopy(M)
    infer_tiles!(M)
    n = 1
    while M′ != M
        # showmatrix(M)
        copyto!(M′, M)
        infer_tiles!(M)
        n += 1
    end

    return M, n
end

# omg these are primes.  sus for part 2.  or notable, i reckon something something chinese remainder theorem or prime factorisation
BASE_PRINT_TIMES = Dict(
    '|' => 2,
    '-' => 3,
    'F' => 5,
    '7' => 7,
    'L' => 11,
    'J' => 13,
)

function base_print_time(M, i)
    c = M[i]
    return BASE_PRINT_TIMES[c]
end

# you need to multiply the base print time by the tile's position factor
# The position factor starts at 1; it goes up by 1 for each tile between this tile and the top edge of the board, and it goes up by 1000 for each tile between this tile and the left edge of the board.
function position_factor(M, i)
    y, x = Tuple(i - Index(1, 1))
    return 1 + 1*y + 1000*x
end

function print_time(M, i)
    base_print_time(M, i) * position_factor(M, i)
end

function relevant_positions(M)
    A = []
    for i in CartesianIndices(M)
        if M[i] ∉ ('.', '#')
            push!(A, i)
        end
    end
    A
end

function inferred_tiles!(M)
    # M′ = deepcopy(M)
    A = relevant_positions(M)
    infer!(M)
    B = relevant_positions(M)
    # println(A)
    # println(B)

    # whoops, i misunderstood what we were counting
    # setdiff(B, A)

    # counting the undamaged traces and the traces that you can deduce must be a specific shape
    B
end

function showmatrix(M)
    for row in eachrow(M)
        println(join(row))
    end
    println()
end

function part1(data)
    M = deepcopy(data)
    # showmatrix(M)
    # i = Index(1, 1)
    # i = Index(3, 2)
    # valid_adjacencies(M, i)
    # c = infer_tile(M, i)
    # @assert !isnothing(c)
    # M[i] = c
    # infer_tiles!(M)
    # showmatrix(M)
    # infer_tiles!(M)
    # showmatrix(M)
    # infer_tiles!(M)
    # showmatrix(M)
    # return
    # infer_tiles!(M)
    # A = infer!(M)
    # showmatrix(M)
    # A

    # M = fill('.', 26, 3)
    # i = Index(26, 3)
    # M[i] = 'J'
    # print_time(M, i)
    sum(print_time(M, i) for i in inferred_tiles!(M))
end


### Part 2 ###

function remaining_tiles(M)
    A = []
    for i in CartesianIndices(M)
        if M[i] == '.'
            push!(A, i)
        end
    end
    return A
end

function finish_solution_(M)
    A = remaining_tiles(M)
    Q = Queue{Any}()

    # start with first remaining tile
    for (d, c) in connections(M, i)
        push!(Q, (i + d, c))
    end

    while !isempty(Q)
    end

    return nothing
end

# dfs i guess, very slow though
function finish_solution(M)
    M = deepcopy(M)
    infer!(M)

    # pick the first remaining blank
    i = findfirst(==('.'), M)

    # Base case: nothing left to guess, so check we can trace the connection in one loop
    # isnothing(i) && return M
    if isnothing(i)
        start = findfirst(c -> c != '#', M)
        total = count(!=('#'), M)
        j = start
        d = first(DIRECTIONS′[M[j]])
        n = 0
        single_loop = false

        while true
            j += d
            # walking off the board or onto a non-trace means it's broken
            (hasindex(M, j) && M[j] ∉ ('.', '#')) || break
            # the tile we've stepped onto must connect back to where we came from
            rot180(d) ∈ DIRECTIONS′[M[j]] || break
            n += 1
            if j == start
                single_loop = (n == total)
                break
            end
            # leave by the other side
            d = only(setdiff(DIRECTIONS′[M[j]], [rot180(d)]))
        end

        return single_loop ? M : nothing
    end

    # Branch: try every shape this tile could still be
    for (ds, ch) in DIRECTIONS
        # similar check to case 2 in infer_tile
        ok = true
        for d in cardinal_directions(ndims(M))
            j = i + d
            pointing = hasindex(M, j) && M[j] ∉ ('.', '#') && rot180(d) ∈ DIRECTIONS′[M[j]]

            if d ∈ ds
                if !hasindex(M, j) || M[j] == '#' || !(M[j] == '.' || pointing)
                    ok = false
                    break
                end
            elseif pointing
                ok = false
                break
            end
        end
        ok || continue

        # guess this shape and recurse
        M′ = deepcopy(M)
        M′[i] = ch

        result = finish_solution(M′)
        !isnothing(result) && return result
    end

    # If every guess failed, or there were no shapes that work in this slot given the context, we return nothing so that we can backtrack
    return nothing
end

const BAD = Ref(false)

function candidates(M, i)
    C = []
    for (ds, ch) in DIRECTIONS
        ok = true
        for d in cardinal_directions(ndims(M))
            j = i + d
            pointing = hasindex(M, j) && M[j] ∉ ('.', '#') && rot180(d) ∈ DIRECTIONS′[M[j]]
            if d ∈ ds
                if !hasindex(M, j) || M[j] == '#' || !(M[j] == '.' || pointing)
                    ok = false
                    break
                end
            elseif pointing
                ok = false
                break
            end
        end
        ok && push!(C, ds => ch)
    end
    return C
end

function infer_tile(M, i)
    M[i] == '.' || return nothing
    C = candidates(M, i)
    isempty(C) && (BAD[] = true)
    return length(C) == 1 ? last(only(C)) : nothing
end

function probe!(M)
    total = count(!=('#'), M)
    progress = true
    while progress
        progress = false
        for i in CartesianIndices(M)
            M[i] == '.' || continue
            nbrs = [i + d for d in cardinal_directions(ndims(M))]
            survivors = Char[]
            for (ds, ch) in candidates(M, i)
                M′ = copy(M)
                M′[i] = ch
                BAD[] = false
                infer!(M′, nbrs)
                # some blank has no valid shape left
                BAD[] && continue

                # walk the loop through i; if it closes before covering the board, reject
                j, d, n, closed = i, first(ds), 0, false
                while true
                    j += d; n += 1
                    j == i && (closed = true; break)
                    (hasindex(M′, j) && M′[j] ∉ ('.', '#')) || break
                    rot180(d) ∈ DIRECTIONS′[M′[j]] || break
                    d = only(setdiff(DIRECTIONS′[M′[j]], [rot180(d)]))
                end
                closed && n < total && continue

                push!(survivors, ch)
            end
            if length(survivors) == 1
                M[i] = only(survivors)
                infer!(M, nbrs)
                progress = true
            end
        end
    end
    return M
end

function part2(data)
    M = deepcopy(data)

    infer!(M)
    probe!(M)
    println("blanks remaining: ", count(==('.'), M))
    M = finish_solution(M)
    return sum(print_time(M, i) for i in relevant_positions(M))

    # This is where part 1 left off
    # infer!(M)
    # finish_solution(M)

    # F = infer!(deepcopy(data))[1]
    # M = merge_loops!(finish_solution(data), F)
    # return sum(print_time(M, i) for i in relevant_positions(M))

    # M = merge_loops!(finish_solution(data))
    # return sum(print_time(M, i) for i in relevant_positions(M))

    M = finish_solution(data)
    sum(print_time(M, i) for i in relevant_positions(M))
end


### Main ###

function main()
    data = parse_input("data09.txt")
    # println(data)

    test = false
    if test
        data = parse_input("data09.test03.txt")

        @time part1_solution = part1(data)
        @assert part1_solution == 1853455
        println("Part 1: $part1_solution")

        @time part2_solution = part2(data)
        @assert part2_solution == 2663193
        println("Part 2: $part2_solution")
        return
    end

    # Part 1
    @time part1_solution = part1(data)
    @assert part1_solution == 7966856582
    println("Part 1: $part1_solution")

    # Part 2
    @time part2_solution = part2(data)
    # @assert part2_solution ==
    println("Part 2: $part2_solution")
end

main()
