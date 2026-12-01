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
    # M = readlines_into_char_matrix(input_file)
    # S = strip(read(input_file, String))
    L = strip.(readlines(input_file))
    # L = get_integers.(L)
    return L
end


### Part 1 ###

function part1(data)
    prod([parse(Int, t[1]) for t in sort(collect(countmap(data)), by=t -> t[2], rev=true)[1:3]])
end


### Part 2 ###

function part2(data)
    prod([parse(Int, t[1]) for t in sort(collect(countmap(data)), by=t -> t[2], rev=false)[1:3]])
end


### Main ###

function main()
    data = parse_input("data01.txt")
    # data = parse_input("data01.test.txt")
    # println(data)

    # Part 1
    part1_solution = part1(data)
    @assert part1_solution == 225441216
    println("Part 1: $part1_solution")

    # Part 2
    part2_solution = part2(data)
    @assert part2_solution == 62025920
    println("Part 2: $part2_solution")
end

main()
