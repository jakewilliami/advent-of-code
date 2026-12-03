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


### Parse Input ###

function parse_input(input_file::String)
    M = readlines_into_char_matrix(input_file)
    return M
    # S = strip(read(input_file, String))
    # L = strip.(readlines(input_file))
    # L = get_integers.(L)
    return L
end


### Part 1 ###

function part1(data)
    s = 0
    for i in CartesianIndices(data)
        c = data[i]
        if c == '#'
            # check if there is a diagonal one
            j = i + INDEX_BOTTOM_RIGHT
            while hasindex(data, j)
                if data[j] == '#'
                    # now double check that it has the appropriate corners
                    # (y, x)
                    iy, ix = i.I
                    jy, jx = j.I
                    bottom_left = CartesianIndex((jy, ix))
                    top_right = CartesianIndex((iy, jx))
                    if data[bottom_left] == '#' && data[top_right] == '#'
                        s += 1
                        # break
                    end
                end
                j += INDEX_BOTTOM_RIGHT
            end
        end
    end
    s
end


### Part 2 ###

# manhattan
function mdist(i, j)
    # hypot(Tuple(idx1 - idx2)...)
    # sum(abs, Tuple(idx1 - idx2))
    sum(abs, Tuple(i - j))
end

function part2(data)
    seen = Set()
    s = 0
    for i in CartesianIndices(data)
        c = data[i]
        if c == '#'
            # look for any size N
            for side_n in 1:maximum(size(data))
                for j in CartesianIndices(data)
                    c2 = data[j]
                    # if side_n == 3 && j == CartesianIndex((2, 1))
                    if side_n == 4 && i == CartesianIndex((1, 2)) && mdist(i, j) == side_n
                        # println("n=$side_n, j=$j, c2=$c2, dist=$(mdist(i, j))")
                    end
                    # look for any next corner that is n length away
                    if c2 == '#' && mdist(i, j) == side_n
                        # compute vector difference
                        δ = j - i
                        σ = i - j
                        δy, δx = δ.I
                        σy, σx = σ.I
                        # also compute the vector difference in the other direction for the other corner
                        # δ′ = CartesianIndex((δx, δy))
                        # this is really inefficient.  also i have no idea why i needed to compute σ and do it like that, i just implemented it and hoped it worked.  horrible solution to a horrible problem.
                        δ′ = CartesianIndex((δx, σy))
                        # if the other corners exist then it's a square
                        # k1 = j + δ′
                        # k2 = i + δ′
                        k1 = i + δ′
                        k2 = k1 + δ
                        if side_n == 4 && j == CartesianIndex((2, 5))
                            println("i=$i, j=$j, δ=$δ, δ′=$δ′, k1=$k1, k2=$k2")
                        end
                        Set((i, j, k1, k2)) ∈ seen && continue
                        if hasindex(data, k1) && data[k1] == '#' && hasindex(data, k2) && data[k2] == '#'
                            push!(seen, Set((i, j, k1, k2)))
                            s += 1
                        end
                    end
                end
            end
        end
    end

    return s
    for i in CartesianIndices(data)
        c = data[i]
        if c == '#'
            # check if there is a diagonal one
            j = i + INDEX_BOTTOM_RIGHT
            while hasindex(data, j)
                if data[j] == '#'
                    # now double check that it has the appropriate corners
                    # (y, x)
                    iy, ix = i.I
                    jy, jx = j.I
                    bottom_left = CartesianIndex((jy, ix))
                    top_right = CartesianIndex((iy, jx))
                    if data[bottom_left] == '#' && data[top_right] == '#'
                        s += 1
                        # break
                    end
                end
                j += INDEX_BOTTOM_RIGHT
            end
        end
    end
    s
end


### Main ###

function main()
    data = parse_input("data03.txt")
    # data = parse_input("data03.test.txt")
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
