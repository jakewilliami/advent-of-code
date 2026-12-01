# We are given a list of integers (representing ID numbers of containers).
#
# Part one requires us to find the three most common "type" (ID).  The answer
# is the product of those three IDs.  Part two simply reverses this; we are to
# find the three _least_ common IDs and compute the product of their IDs.
#
# Very simple problem to kick off the year.  No issues, and I did this very
# quickly using `countmap` from `StatsBase`.  I could have implemented this
# myself rather than bringing in a whole dependency for this, but I don't
# really want to.


using StatsBase, OrderedCollections


### Parse Input ###

parse_input(input_file::String) = parse.(Int, readlines(input_file))


### Part 1 ###

function part1(data::OrderedDict{Int, Int})
    data′ = sort(data, byvalue=true, rev=true)
    prod(x for x in first(keys(data′), 3))
end


### Part 2 ###

function part2(data::OrderedDict{Int, Int})
    data′ = sort(data, byvalue=true, rev=false)
    prod(x for x in first(keys(data′), 3))
end


### Main ###

function main()
    data = parse_input("data01.txt")
    freqs = OrderedDict(countmap(data))

    # Part 1
    part1_solution = part1(freqs)
    @assert part1_solution == 225441216
    println("Part 1: $part1_solution")

    # Part 2
    part2_solution = part2(freqs)
    @assert part2_solution == 62025920
    println("Part 2: $part2_solution")
end

main()
