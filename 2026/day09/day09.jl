# We are given a grid representing a damaged circuit board.  Tiles that look like '#' are
# obstructions, and '.' are "damaged" (for all intents, blank) tiles.  There is some
# information about "traces" on the board, which connect tiles in exactly two cardinal
# directions.  The damaged tiles should have traces but they are unknown.
#
# In part 1 of the problem, we are asked to deduce as many of the damaged traces as possible.
# This was a simple premise but took a fair bit of trial and error to implement because
# I had some poorly structured data and had to figure out the best way of checking everything
# we need to.  Because every trace connects in exactly two directions, we can determine
# which shapes are compatible with its neighbours.  If only one shape is possible (based on
# how its neighbours connect to it), we know the shape it must have.  Filling that in
# provides more information for *its* neighbours; and repeat. (In constraints satisfaction
# programming, this is apparently called constraint propagation.)
#
# Part 2 was of course harder; we are asked to find a single closed loop that connects all
# traces (a Hamiltonian cycle!).  Because each trace connects in exactly two directions,
# any closed loop that does not encompass the entire board cannot be part of a valid
# solution (there would be no way to connect the remaining traces to the loop).  We use
# this additional constraint to make further deductions by temporarily assigning candidate
# shapes, and rejecting those that produce contradictions or premature loops.  If only one
# candidate survives, it must be the correct shape.  If any damaged traces remain unresolved,
# we can use recursive backtracking to explore the remaining possibilities until a valid
# solution is found.  This is a form of DFS, where we return to a previous board
# configuration whenever a candidate fails to produce a valid solution.
#
# AI has been helpful this year.  When I am (inevitably) stuck on a problem (usually in
# part 2), or I have a bug somewhere, I can ask a clanker for advice and it usually has
# pretty good ideas (such as how better to structure required data, decoupling certain
# pieces of logic, or algorithmic help).  This really helps me to understand a solution
# to this problem.  In previous years, I would have either asked Reddit for help, or
# read other solutions until I have an idea of how to do it.  Talking with an LLM is
# useful because you can iterate over solutions or ask additional questions (the likes
# of which would be mocked on Reddit!).


using AdventOfCode.Types, AdventOfCode.Parsing, AdventOfCode.Multidimensional
using DataStructures


### Parse Input ###

const Index = CartesianIndex{2}

parse_input(input_file::String) = readlines_into_char_matrix(input_file)


### Part 1 ###

# Every trace connects in exactly two directions, so each shape is a pair of directions
const DIRECTIONS_OF = Dict{Char, UnorderedPair{Index}}(
    '-' => UnorderedPair(INDEX_LEFT, INDEX_RIGHT),
    '|' => UnorderedPair(INDEX_ABOVE, INDEX_BELOW),
    'F' => UnorderedPair(INDEX_BELOW, INDEX_RIGHT),
    '7' => UnorderedPair(INDEX_BELOW, INDEX_LEFT),
    'L' => UnorderedPair(INDEX_ABOVE, INDEX_RIGHT),
    'J' => UnorderedPair(INDEX_ABOVE, INDEX_LEFT),
)

# What trace shapes could possibly exist at position i, given its neighbouring tiles?
#
# Each neighbour either requires a connection, forbids a connection, or imposes no immediate
# constraint if its shape is still unknown.
function candidate_shapes(M::Matrix{Char}, i::Index)
    required = Set{Index}()
    forbidden = Set{Index}()

    for d in cardinal_directions(ndims(M))
        j = i + d

        if !hasindex(M, j) || M[j] == '#'
            push!(forbidden, d)
        elseif M[j] == '.'
            # Damaged traces impose no immediate constraint
            continue
        elseif rot180(d) ∈ DIRECTIONS_OF[M[j]]
            # The neighbouring trace connects towards i
            push!(required, d)
        else
            # The neighbouring trace does not connect towards i
            push!(forbidden, d)
        end
    end

    # A candidate must include every required direction and no forbidden directions
    return Char[
        shape for (shape, ds) in DIRECTIONS_OF
        if required ⊆ ds && isdisjoint(ds, forbidden)
    ]
end

# Helper function to get the adjacent cardinal indices from some index i
neighbour_indices(i::Index) =
    (i + d for d in cardinal_directions(2))

# Infer blank tiles until no further deductions can be made.  Fill in every blank tile that
# has one possible shape; once a trace is inferred, its neighbours become more constrained,
# so we add them to the queue for reconsideration.
#
# We return false if some blank has no possible shape (a contradiction).
#
# In constraints satisfaction programming, apparently this idea is called propagation.  (But
# to me, infer is just as good a name for this function.)
function infer!(M::Matrix{Char}, seeds = CartesianIndices(M))
    Q = Queue{Index}()

    # Instantiate queue with seeds
    for i in seeds
        enqueue!(Q, i)
    end

    while !isempty(Q)
        i = dequeue!(Q)
        hasindex(M, i) || continue
        M[i] == '.' || continue

        C = candidate_shapes(M, i)

        # No possible shape means the current board is inconsistent
        isempty(C) && return false

        # If multiple shapes remain possible, we cannot yet resolve this tile
        length(C) == 1 || continue

        M[i] = only(C)

        # The newly resolved trace may constrain its neighbours
        for j in neighbour_indices(i)
            enqueue!(Q, j)
        end
    end

    # NOTE: just because we have got here doesn't necessarily mean we've deduced everything
    # that is logically possible.  It just means that we've deduced everything possible
    # using our local set of rules (checking tiles that have one possible shape).  This
    # distinction becomes relevant in part 2!
    return true
end

is_trace(c::Char) = haskey(DIRECTIONS_OF, c)

# The relevant positions are those with traces on them (whether inferred or otherwise)
trace_positions(M::Matrix{Char}) = findall(is_trace, M)

const BASE_PRINT_TIMES = Dict{Char, Int}(
    '|' => 2,
    '-' => 3,
    'F' => 5,
    '7' => 7,
    'L' => 11,
    'J' => 13,
)

# The "base print time" is the time it takes to print an individual tile.
function base_print_time(M::Matrix{Char}, i::Index)
    c = M[i]
    haskey(BASE_PRINT_TIMES, c) || error("Unhandled tile '$c'")
    return BASE_PRINT_TIMES[c]
end

# The "position factor" starts at 1, and goes up by 1 for each tile between tile at
# position i and the top edge of the board (i.e., along the y axis), and goes up by
# 1000 for each tile between tile at position i and the left edge of the board (along
# the x axis).
function position_factor(i::Index)
    y, x = Tuple(i)
    return y + 1000*(x - 1)
end

# The time it takes to print a tile on the mainboard (in μs) is the "base print time"
# multiplied by the tile's "position factor".  This is presumably because the PCB printer
# takes time to move its head to the position on the mainboard.
function time_to_print(M::Matrix{Char}, i::Index)
    return base_print_time(M, i) * position_factor(i)
end

# Total time required to print all known traces
function time_to_print(M::Matrix{Char})
    return sum(i -> time_to_print(M, i), trace_positions(M); init = 0)
end

function part1(data::Matrix{Char})
    M = copy(data)

    # Infer as many tiles in the grid as possible, and then return the positions of all
    # undamaged traces and the traces we have inferred (i.e., everything that isn't blank
    # or an obstruction).  Once we have that, we can compute (and sum) the print time
    # for each trace.
    infer!(M) || error("Board contains inconsistent tiles; impossible to solve")
    return time_to_print(M)
end


### Part 2 ###

# Follow a trace until we either return to the starting position or encounter a damaged tile
# or an invalid connection
#
# Because every trace connects in exactly two directions, we leave each tile in the direction
# other than the one we entered from.
#
# Returns the length of the closed loop, or nothing if no loop was found.
function closed_loop_length(M::Matrix{Char}, start::Index)
    i, n, d = start, 0, first(DIRECTIONS_OF[M[start]])

    while true
        j = i + d

        # The next position must contain a known trace
        (hasindex(M, j) && is_trace(M[j])) || return nothing

        # The next trace must connect back to the current trace
        ds = DIRECTIONS_OF[M[j]]
        incoming = rot180(d)
        incoming ∈ ds || return nothing

        n += 1

        # Returning to the starting position completes the loop
        j == start && return n

        # Continue through the other connection
        d = only(d′ for d′ in ds if d′ != incoming)
        i = j
    end
end

# Check that every non-obstructed tile belongs to a single closed loop.
#
# A fully resolved board is not necessarily a valid solution, as the traces may form
# disconnected loops.
function is_single_loop(M::Matrix{Char})
    any(==('.'), M) && return false

    start = findfirst(is_trace, M)
    isnothing(start) && return false

    return closed_loop_length(M, start) == count(!=('#'), M)
end

# Temporarily assign a shape to a blank tile and infer its resulting constraints.
#
# We reject the assignment if it produces a contradiction (see invalid states of infer!) or
# a (premature)closed loop that doesn't use the whole board.
#
# Returns the board (matrix), or nothing if the assignment is impossible.
function try_shape(M::Matrix{Char}, i::Index, shape::Char, total::Int)
    M′ = copy(M)
    M′[i] = shape

    infer!(M′, neighbour_indices(i)) || return nothing

    n = closed_loop_length(M′, i)
    !isnothing(n) && n < total && return nothing

    return M′
end

# Constraint-solving technique.  Eliminate candidate shapes by temporarily assigning them,
# then checking whether they produce contradictions.  If only one candidate survives, the
# shape must be correct.  Commit that assignment and infer based on that.  Repeat until
# no further deductions can be made.
function probe!(M::Matrix{Char})
    infer!(M) || return false

    total = count(!=('#'), M)
    progress = true

    while progress
        progress = false

        for i in CartesianIndices(M)
            M[i] == '.' || continue

            survivors = Char[]

            for shape in candidate_shapes(M, i)
                M′ = try_shape(M, i, shape, total)
                isnothing(M′) && continue
                push!(survivors, shape)
            end

            # Every possible assignment leads to a contradiction
            isempty(survivors) && return false

            # Exactly one assignment remains possible
            if length(survivors) == 1
                M[i] = only(survivors)
                infer!(M, neighbour_indices(i)) || return false
                progress = true
            end
        end
    end

    return true
end

# Complete a partially repaired board using recursive backtracking.
#
# Assume constraints have already been propagated.  For each blank tile, try every possible
# shape and infer based on that choice, before recursively attempting to to complete the
# board.
#
# Return the first valid solution, or nothing if no solution can be found.
function solve_loop(M::Matrix{Char}, total::Int = count(!=('#'), M))
    i = findfirst(==('.'), M)
    # Base case: all traces are known, so check that they form a single loop
    isnothing(i) && return is_single_loop(M) ? M : nothing

    # Recursively explore each possible assignment
    for shape in candidate_shapes(M, i)
        M′ = try_shape(M, i, shape, total)
        isnothing(M′) && continue

        result = solve_loop(M′, total)
        !isnothing(result) && return result
    end

    # Every possible assignment failed; backtrack
    return nothing
end

function part2(data::Matrix{Char})
    M = copy(data)
    probe!(M) || error("Board contains inconsistent tiles; impossible to solve")

    M = solve_loop(M)
    isnothing(M) && error("No valid solution found")

    return time_to_print(M)
end


### Main ###

function main()
    data = parse_input("data09.txt")

    # Part 1
    part1_solution = part1(data)
    @assert part1_solution == 7966856582
    println("Part 1: $part1_solution")

    # Part 2
    part2_solution = part2(data)
    @assert part2_solution == 8632973240
    println("Part 2: $part2_solution")
end

main()
