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
    A = []
    for l in L
        l = l[length("acc = ")+1:end]
        ll = strip.(split(l, "if"))
        a, b = nothing, nothing
        if length(ll) == 1
            a = only(ll)
        else
            @assert length(ll) == 2
            a, b = ll
        end
        p = split(a)

        # op
        # i think every equation can be written as f(c) = s*a + c, so op never changes actually
        op = +;

        # commutitive
        acc_modifier = 1
        if p[end] == "acc"
            @assert p[end-1] == "-"
            acc_modifier = -1
            # x - y == -y + x bc commutativity
            p = ["acc", op, parse(Int, p[1])]
        else
            p = ["acc", op, parse(Int, p[end])]
        end

        # handle conditional
        # if contains(l, " if ")
        if !isnothing(b)
            # TODO: conditional
            p′ = split(b)
            @assert length(p′) == 3
            cop = nothing;
            if p′[2] == ">"
                cop = >;
            elseif p′[2] == "<"
                cop = <;
            else
                error("unhandled cop")
            end
            push!(A, (:cond, op, acc_modifier, p[end], (cop, parse(Int, p′[end]))))
        else
            # TODO: plain acc or decc
            push!(A, (:plain, op, acc_modifier, p[end]))
        end
    end
    # L = get_integers.(L)
    return A
end


### Part 1 ###

function part1(data)
    r = 2026
    for p in data
        t = p[1]
        op = p[2]
        r′ = op(r * p[3], p[4])
        if t == :plain
            r = r′
        elseif t == :cond
            if p[end][1](r, p[end][end])
                r = r′
            end
        else
            error("unhandled t")
        end
    end
    return r
end


### Part 2 ###

# TODO: probably something to do with the conditions...  i think we have to work backwards, something to do with ranges and what those conditions allow
function part2_(data)
    # start with a certain range and work backwards
    R = [2026]

    for p in reverse(data)
        # f(a) = s*a + c
        op = p[2]
        s = p[3]
        c = p[4]

        # so in order to get a from this equation, a = s*(f(a) - c)
    end
end

function part2(data)
    ivs = [(2026, 2026)]
    for ins in reverse(data)
        ivs = merge_ivs(preimage(ivs, ins))
    end
    return sum(hi - lo + 1 for (lo, hi) in ivs)
end

# assistance from clanker to understand exactly how to work backwards from here
#
# For a function f and a set of output values S, the preimage is the set of all inputs a where f(a) lands in S
#
# note: ivs = intervals, ins = instructions
# returns a vector of ranges
#
# https://en.wikipedia.org/wiki/Image_(mathematics)
function preimage(ivs, ins)
    # f(a) = s*a + c
    s, c = ins[3], ins[4]

    # the output is
    out = UnitRange{Int}[]

    # for each range
    for r in ivs
        lo, hi = extrema(r)

        # handle the plain instruction first
        # f(a) = s*a + c => a = s*(f(a) - c)
        a_lo, a_hi = lo - c, hi - c
        if s == -1
            # if s is -1, then you can write a ais -f(a) + c => c - f(a)
            a_lo, a_hi = c - hi, c - lo
        end

        # now we have to account for conditions
        # a < Y or a < Y
        if ins[1] == :cond
            cop, Y = ins[end][1], ins[end][end]

            # if conditional operator is less than (<),
            # then a must be >= Y
            # a < Y, which for integers means a <= Y - 1. So we clip the top of the inverted range:
            # a_hi = min(a_hi, Y - 1)
            # Anything above Y - 1 could not have run the instruction, so it can't have produced these outputs this way.
            if cop == <
                # case 2: skipped, so a >= Y
                a_hi = min(a_hi, Y - 1)
                push!(out, max(lo, Y):hi)
            else
                @assert cop == >
                # case 2: skipped, so a <= Y
                a_lo = max(a_lo, Y + 1)
                push!(out, lo:min(hi, Y))
            end
        end

        push!(out, a_lo:a_hi)
    end

    return filter(!isempty, out)
end

function merge_ranges(ivs::Vector{UnitRange{Int}})
    isempty(ivs) && return ivs

    sort!(ivs)
    # sort!(ivs, by = first)
    out = [first(ivs)]

    for r in ivs[2:end]
        # the most recently merged range
        last_r = out[end]

        # if the range overlaps
        if first(r) <= last(last_r) + 1
            out[end] = first(last_r):max(last(last_r), last(r))
        else
            # otherwise we don't have to merge, we can just add to output
            push!(out, r)
        end
    end

    return out
end

function part2(data)
    ivs = [2026:2026]

    for (i, ins) in enumerate(reverse(data))
        # println("$i/$(length(data))")
        ivs = merge_ranges(preimage(ivs, ins))
    end

    return sum(length(r) for r in ivs)
end

### Main ###

function main()
    data = parse_input("data11.txt")
    # data = parse_input("data11.test01.txt")
    # data = parse_input("data11.test02.txt")
    # println(data)

    # Part 1
    part1_solution = part1(data)
    # @assert part1_solution == 3154962
    println("Part 1: $part1_solution")

    # Part 2
    part2_solution = part2(data)
    # @assert part2_solution ==
    println("Part 2: $part2_solution")
end

main()
