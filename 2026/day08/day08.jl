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
    L = split.(strip.(readlines(input_file)))
    # Seed: abcde
    # Password start: 60
    # Password length: 8
    @assert length(L) == 3
    return L[1][end], parse(Int, L[2][end]), parse(Int, L[3][end])

    # L = get_integers.(L)
    return L
end


### Part 1 ###

function read_range(io, start, len)
    seek(io, start)
    return String(read(io, len))
end

# On each step N (starting with N=1), find the N letters that start from the Nth letter in the string, and copy those letters in the reverse order to the end of the string. So, step 1 would use just the first letter of the string, step 2 would use the 2 letters starting with the 2nd letter in the string, step 3 would use the 3 letters starting with the 3rd letter in the string, and so on.
function extend_pass(seed, password_start, password_length)
    # remove 1 from start?  why?
    n = length(seed)
    i = 0
    io = IOBuffer()
    print(io, seed)
    while true
        len = i + 1
        s = read_range(io, i, len)
        seekend(io)
        for j in length(s):-1:1
            print(io, s[j])
        end
        n += len
        i += 1
        if n >= ((password_start - 1) + password_length)
            return read_range(io, password_start - 1, password_length)
        end
    end
end

function _extend_pass(seed, password_start, password_length)
    n = length(seed)
    i = 1
    chunk_len = 1
    io = IOBuffer()
    print(io, seed)
    while true
        s = read_range(io, i, i)
        n += i
        seekend(io)
        print(io, s)
        i += 1
        if n >= password_start + password_length
            return read_range(io, password_start, password_length)
        end
    end
end

function part1(data)
    seed, password_start, password_length = data
    extend_pass(seed, password_start, password_length)
end


### Part 2 ###

function char_at_pth(seed, p)
    L = length(seed)

    # len(S(n)) = len(seed) + n*(n+1)//2


    if p <= L
        return seed[p]
    end


    q = p - L

    lo, hi = 1, 2 * isqrt(q) + 2
    while lo < hi
        mid = (lo + hi) ÷ 2
        if mid * (mid + 1) ÷ 2 >= q
            hi = mid
        else
            lo = mid + 1
        end
    end
    N = lo

    k = q - (N - 1) * N ÷ 2

    src = 2N - k

    return char_at_pth(seed, src)
end

function part2(data)
    seed, password_start, password_length = data
    password_start += 100_000_000_000_000
    # this failed after 15 minutes due to not enough memory...
    # extend_pass(seed, password_start, password_length)

    # char_in_password(seed, 100)
    join(char_at_pth(seed, password_start + i) for i in 0:password_length-1)
end


### Main ###

function main()
    data = parse_input("data08.txt")
    # data = parse_input("data08.test.txt")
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
