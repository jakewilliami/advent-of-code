# The puzzle input is a character grid ("map") of "trees" (represented with an
# octothorpe, '#').
#
# The goal of part 1 is to find all of the number of times that four trees
# occur in a square shape (i.e., at the four corners of a grid-aligned square).
# Part 2 was the same concept, but the square didn't have to be grid-aligned.
# That is, the square could be rotated.
#
# My idea for part 1 is simple: for each tree in the grid, assume it is the top
# left corner of a square.  Now go down diagonally, and for each tree you find
# in the diagonal position, check if the respective top right and bottom left
# corners have trees.  If so, count this towards the result.  Keep going until
# all possibilities are exhausted.
#
# Part 2 was much more difficult for me.  My original solution (which worked
# very slowly) was to iterate over all pairs of trees, and for each possible
# edge size (for the square), check if the other corners were the same distance.
# It was a very gross solution.
#
# Part 2 was actually much simpler than I originally thought.  You don't actually
# have to do anything manual with the edge length or any computation of distance
# between two vertices.  Julia handles all of that in its Cartesian arithmetic.
# The key here though is to compute the *perpendicular* index offset, so that
# (for example) you compute the bottom left point of a square.  For example:
#   top offset           = top right - top left
#   perpendicular offset = rotate 90 ( top offset )
#   bottom left          = top left + perpendicular offset
#
# I realised this was the solution, based on the example input, which is how I
# ended up solving the problem, but it seemed arbitrary at the time.  I didn't
# quite understand why it worked [1] until I thought about what we were doing.
#
# [1]: github.com/jakewilliami/advent-of-code/blob/9635b8fa/2026/day03/day03.jl#L85-L93

using AdventOfCode.Parsing, AdventOfCode.Multidimensional


### Parse Input ###

parse_input(input_file::String) = readlines_into_char_matrix(input_file)


### Part 1 ###

function part1(data::Matrix{Char})
    s = 0

    for i in CartesianIndices(data)
        data[i] == '#' || continue

        # Go down the grid diagonally checking for any squares we can make
        #
        # You can do this with any other corner, too, and the calculation
        # will be slightly different but the result equivalent. Arguably,
        # the calculation is simpler if you don't do it diagonally, but
        # that's what I thought of first so that's how it is.
        j = i + INDEX_BOTTOM_RIGHT
        while hasindex(data, j)
            if data[j] != '#'
                j += INDEX_BOTTOM_RIGHT
                continue
            end

            # If we get here, we have found two diagonal points of a square.
            # Now we can simply check if the other points make a square.
            iy, ix = i.I
            jy, jx = j.I

            # Bottom left
            k1 = CartesianIndex((jy, ix))

            # Top right
            k2 = CartesianIndex((iy, jx))

            # Count it if it is a square and keep looking diagonally
            s += data[k1] == '#' && data[k2] == '#'
            j += INDEX_BOTTOM_RIGHT
        end
    end

    return s
end


### Part 2 ###

function part2(data::Matrix{Char})
    A, s = findall(==('#'), data), 0

    # First, iterate over all pairs of possible corners
    for i in A
        for j in A
            # They must not be the same corner
            i == j && continue

            # Compute the vector difference in corners
            δ = j - i

            # Rotate δ by 90° to get the angle perpendicular to the current side
            δ′ = rotr90(δ)

            # Now compute the other two corners
            k1 = i + δ′
            k2 = j + δ′

            # Count it if the two other corners make up a square
            s += tryindex(data, k1) == '#' && tryindex(data, k2) == '#'
        end
    end

    # Because of the way we iterate every pair of indices, each square is found once
    # from each of its four corners.  As such, we need to divide our answer by four
    # to get the distinct number of squares.
    return s ÷ 4
end


### Main ###

function main()
    data = parse_input("data03.txt")

    # Part 1
    part1_solution = part1(data)
    @assert part1_solution == 394
    println("Part 1: $part1_solution")

    # Part 2
    part2_solution = part2(data)
    @assert part2_solution == 1968
    println("Part 2: $part2_solution")
end

main()
