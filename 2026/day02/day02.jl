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
    return L[1]
end


### Part 1 ###

A = "roygbv" # TODO: circular arrays?

function part1(data)
    d = 0
    i = 1
    k0 = 1
    while i <= length(data)
        c = data[i]
        k = findfirst(==(c), A)
        if k == k0
            # if it's the same character then you have to wrap around fully
            d += length(A)
        elseif k0 > k
            # then we have wrapped around, add the rest of the string plus the extra
            d += length(A) - k0 + k
        else
            d += k - k0
        end
        # println("i=$i c=$c k0=$k0 k=$k thisd=$(k0 > k ? length(A) - k0 + k : k - k0) d=$d")
        k0 = k
        i += 1
    end
    return d
end

function _part1(data)
    d = 0
    i = 1
    while i <= length(data)
        c = data[i]
        k = findfirst(==(c), A)
        c2 = A[mod1(k+1, length(A))]
        j = findnext(c2, data, i)
        if j === nothing
            return d
        end
        println("$i $c $c2 $j $d")
        d += j - i
        i = j
    end
    return d
end


### Part 2 ###

A = "roygbv"

function part2(data)
    D = countmap(data)  # assumes they are all there, TODO: use decrementer
    for c in A
        if !haskey(D, c)
            D[c] = 0
        end
    end
    i = 1
    S = "r"
    d = 0
    c = 'r'
    while i <= length(data)
        # c = S[i]
        k = findfirst(==(c), A)
        c1 = A[mod1(k - 1, length(A))]
        c2 = A[mod1(k - 2, length(A))]
        c3 = A[mod1(k - 3, length(A))]
        c4 = A[mod1(k - 4, length(A))]
        c5 = A[mod1(k - 5, length(A))]
        c0 = c
        d0=d
        # case 1: the full rotation
        if D[c] > 0
            # S *= c
            d += 6
            D[c] -= 1
        elseif D[c1] > 0
            # S *= c1
            d += 5
            c = c1
            D[c1] -= 1
        elseif D[c2] > 0
            # S *= c2
            d += 4
            c = c2
            D[c2] -= 1
        elseif D[c3] > 0
            # S *= c3
            d += 3
            c = c3
            D[c3] -= 1
        elseif D[c4] > 0
            # S *= c4
            d += 2
            c = c4
            D[c4] -= 1
        elseif D[c5] > 0
            # S *= c5
            d += 2
            c = c5
            D[c5] -= 1
        else
            error("unreachable")
        end
        # println("i=$i d0=$d0 d=$d δ=$(d-d0) c0=$c0 c=$c")
        i += 1
    end
    return d

    # S = repeat('r', D['r']) * repeat('r', D['r'])

    d = 0
    i = 1
    k0 = 1
    while i <= length(data)

        c = data[i]

        c = data[i]
        k = findfirst(==(c), A)
        if k == k0
            # if it's the same character then you have to wrap around fully
            d += length(A)
        elseif k0 > k
            # then we have wrapped around, add the rest of the string plus the extra
            d += length(A) - k0 + k
        else
            d += k - k0
        end
        # println("i=$i c=$c k0=$k0 k=$k thisd=$(k0 > k ? length(A) - k0 + k : k - k0) d=$d")
        k0 = k
        i += 1
    end
    return d
end


### Main ###

function main()
    data = parse_input("data02.txt")
    # data = parse_input("data02.test.txt")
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
