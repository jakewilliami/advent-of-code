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
using ProgressMeter


### Parse Input ###

function parse_input(input_file::String)
    # M = readlines_into_char_matrix(input_file)
    # S = strip(read(input_file, String))
    L = strip.(readlines(input_file))
    # L = get_integers.(L)
    return L
end


### Part 1 ###

OL = "roygbv"

# Stolen:
#   github.com/jakewilliami/LinearShiftRegisters.jl/blob/c2c24a9d/src/LinearShiftRegisters.jl#L5-L31
function _repeated_substring(source)
    len = length(source)

    # had to account for weird edge case in which length 2 vectors always returns themselves
    if len < 3
        len == 1 && return nothing

        s1, s2 = source
        if len == 2 && s1 == s2
            return s1
        else
            return nothing
        end
    end

    # Check candidate strings
    for i in 1:(len ÷ 2 + 1)
        repeat_count, remainder = divrem(len, i)

        # Check for no leftovers characters, and equality when repeated
        if remainder == 0 && source == repeat(source[1:i], repeat_count)
            return source[1:i], repeat_count
        end
    end

    return nothing
end

function find_repeating(s)
    D = Dict()
    for i in 1:length(s)
        for j in i+1:length(s)
            substr = s[i:j]
            r = _repeated_substring(substr)
            isnothing(r) && continue
            r, n = r

            if haskey(D, r)
                for k in 1:length(D[r])
                    rng0, n0 = D[r][k]
                    # A = D[r]
                    i0, j0 = rng0.start, rng0.stop
                    if i == i0 && n0 < n
                        D[r][k] = (i:j, n)
                        break
                    end
                end
            else
                D[r] = [(i:j, n)]
            end
        end
    end

    return D
end

function _part1(data)
    A = []
    # for x in data

    # end
    D = find_repeating(data[1])
    println(data[1])
    map(println, collect(D))
end

function repeat_seq(s, n)
    io = IOBuffer()
    print(io, s)
    for i in 1:(n - length(s))
        print(io, s[mod1(i, length(s))])
    end
    return String(take!(io))
end

function find_shortcuts(s)
    D = Dict()
    for i in 1:length(s)
        for j in i+1:length(s)

        end
    end
end

function check_for_shortcuts(s)
    A = []
    n = length(s)
    for i in 2:length(s)
        ss = s[1:i]
        wcs = findall(==('?'), ss)
        for t in Base.Iterators.product(Base.Iterators.repeated("roygbv", length(wcs))...)
            ss2 = collect(deepcopy(ss))

            # fill in wildcards
            for k in 1:length(wcs)
                ss2[wcs[k]] = t[k]
            end

            ss2 = join(ss2)

            if ss2 == "ovyvo"
                # println(repeat_seq(ss2, n))
            end

            s′ = repeat_seq(ss2, n)

            # fill back in the wildcards
            ss′ = collect(deepcopy(s′))
            for k in 1:length(wcs)
                ss′[wcs[k]] = '?'
            end

            # TODO: calculate savings??

            if join(ss′) == s
                push!(A, t)
                # return t
            end

            # if s′ == s
                # return ss2
            # end
        end
    end

    return A
end

function apply_wildcards(s, t)
    wcs = findall(==('?'), s)
    @assert length(wcs) == length(t)
    s′ = collect(s)
    for k in 1:length(t)
        s′[wcs[k]] = t[k]
    end
    return join(s′)
end

function calculate_savings(s, t)
    s′ = apply_wildcards(s, t)
    A = []

    for i in 1:length(s)
        ss = s′[1:i]
        s′′ = repeat_seq(ss, length(s))

        if s′′ == s′
            push!(A, (ss, length(s) - length(ss)))
        end
    end

    return A
end

function find_best_substring(s, t)
    A = calculate_savings(s, t)
    return sort(A, by = last, rev=true)[1]
end

function find_best_substitute(s)
    A = []
    for t in check_for_shortcuts(s)
        t′ = (t, find_best_substring(s, t)...)
        push!(A, t′)
    end

    a = sort(A, by = last, rev=true)[1]
    # println("    - $a")
    return a
end

function best_instruction_count(s)
    a = find_best_substitute(s)
    return length(a[2])
end

function part1(data)
    A = []

    # for
    # s = "rgbrgbrgbr"
    # s = "?rv"
    s = "o??v???y"
    # s = "??bg?v??"
    # s = "??b?????"
    # s = "???"
    # println(s)
    # A = check_for_shortcuts(s)
    # println(calculate_savings(s, A[1]))
    # println(find_best_substring(s, A[1]))
    # println(find_best_substitute(s))
    # println(best_instruction_count(s))
    # map(println, collect(D))

    # println(repeat_seq("rgb", length("rgbrgbrgbr")))
    res = 0
    @showprogress for s in data
        n = best_instruction_count(s)
        # println("n=$n, s=$s, $(best_instruction_count(s))")
        res += n
    end

    # sum(best_instruction_count(s) for s in data)
    return res

    # o??v???y
end


### Part 2 ###

function check_substring_completes(s, ss)
    N = length(s)
    # s′ = repeat_seq(ss, N)

    for i in length(ss)+1:length(s)
        c1, c2 = s[i], ss[mod1(i, length(ss))]
        wildcard = c1 == '?' || c2 == '?'
        same = c1 == c2
        if !(wildcard || same)
            return false
        end
    end

    return true
end

# I just realised we don't actually need to figure out what the wildcards are!
function part2(data)
    data = join(data)
    N = length(data)

    for i in 1:length(data)
        ss = data[1:i]
        c = check_substring_completes(data, ss)
        # println("ss=$ss, c=$c")
        if c
            return length(ss)
        end
    end
end


### Main ###

function main()
    data = parse_input("data04.txt")
    # data = parse_input("data04.test.txt")
    # println(data)

    # Part 1
    # part1_solution = part1(data)
    # @assert part1_solution == 8117
    # println("Part 1: $part1_solution")

    # Part 2
    part2_solution = part2(data)
    # @assert part2_solution ==
    println("Part 2: $part2_solution")
end

main()
