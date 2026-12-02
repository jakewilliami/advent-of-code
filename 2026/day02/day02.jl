# There is a repeating sequence of "waypoints" (colours; red (r), orange (o), etc.).
# The sequence is: r, o, y, g, b, v
#
# The puzzle input, a "program," is a sequence of instructions of which colour waypoint
# to go next (implicitly starting at the first red waypoint).
#
# We can only go through the (repeating) sequence of waypoints in one way (clockwise),
# so if you are on a red waypoint and your next instruction is to go to another red
# waypoint, you have to look around to red again, effectively taking 6 hops.
#
# In part 1 of the problem, we have to follow the instructions in the program, and
# count how many hops we take in following the program.  This is relatively straight-
# forward
#
# In part 2, we are allowed to reorder the program to maximise the number of hops
# used.
#
# This is a relatively simple problem, but somewhat complex in its premise.  As such,
# I actually misunderstood part 1: I thought it was asking us to read the repeating
# sequence of waypoints, roygbvroygbvroygbv..., jumping to the next character that
# follows the current one in that repeating sequence, summing how far into the string
# each jump goes.  Also, my initial implenentations (both for part 1 and part 2) were
# horribly verbose, as I needed to make sure I had every case covered before doing
# things cleverly.
#
# For part 2, I realised there was probably a nice pattern to just group waypoint
# colours together in decreasing order, but I wasn't confident that it would always
# get the correct output, so my implementation was slightly naïve.  Nevertheless,
# it ended up being rather elegant (in my opinion).


using DataStructures


### Parse Input ###

parse_input(input_file::String) = readchomp(input_file)
const WAYPOINT_SEQ = "roygbv"
const N = length(WAYPOINT_SEQ)


### Part 1 ###

function part1(data)
    # We always start at the red waypoint, which is the first index, 1
    d, i = 0, firstindex(WAYPOINT_SEQ)

    # Iterate over each waypoint in the "program" (data)
    for w in data
        i′ = findfirst(==(w), WAYPOINT_SEQ)

        # Calculate the distance between the next waypoint in the sequence and
        # the current position.
        #
        # There are three cases that are handled by mod1 here:
        #   1. The next waypoint is further along in the sequence, so you don't
        #      have any wrap-around, it's just basic subtraction.
        #   2. The next character is the same as the current, so you have to
        #      do a full roation of (that is, mod1(0, 6) ≡ 6).
        #   3. The next character is earlier on in the sequence, meaning you
        #      already passed it, so you have to have to wrap around and then
        #      some.
        d += mod1(i′ - i, N)
        i = i′
    end

    return d
end


### Part 2 ###

function part2(data)
    # Counter to keep track of what waypoints we have left
    D = counter(data)

    # We always start at a red waypoint, 'r'
    d, w = 0, 'r'

    # Iterate while we still have waypoints left to choose from.  This is slightly
    # inefficient but it is the most deliberate way to check what we mean.
    while sum(values(D)) > 0
        # First, we need to know our position in the waypoint sequence, given the
        # current waypoint w
        i = findfirst(==(w), WAYPOINT_SEQ)

        # Now, we choose the best next character in decreasing order.  The way
        # we do this is by choosing the one that you would take the longest time
        # "travelling" to.  So, we look backwards (as we can only go clockwise).
        for offset in 0:(N - 1)
            # This is the candidate waypoint, but we have to check that this
            # character is still available
            i′ = mod1(i - offset, N)
            w′ = WAYPOINT_SEQ[i′]
            D[w′] > 0 || continue

            # If we reach this branch, we know that w′, the best candidate
            # for the next waypoint, must exist.  So we can "visit" it and
            # add it to our distance travelled.
            d += N - offset
            dec!(D, w′)
            w = w′
            break
        end
    end

    return d
end


### Main ###

function main()
    data = parse_input("data02.txt")

    # Part 1
    part1_solution = part1(data)
    @assert part1_solution == 3529
    println("Part 1: $part1_solution")

    # Part 2
    part2_solution = part2(data)
    @assert part2_solution == 5815
    println("Part 2: $part2_solution")
end

main()
