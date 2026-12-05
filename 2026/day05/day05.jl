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
using Memoization


### Parse Input ###

function parse_input(input_file::String)
    # M = readlines_into_char_matrix(input_file)
    # S = strip(read(input_file, String))
    L = strip.(readlines(input_file))
    # L = get_integers.(L)
    L= [s[2:end-1] for s in split(only(L))]
    A = []
    for s in L
        x = tryparse(Int, s)
        if isnothing(x)
            c = first(s)
            if c == '*'
                push!(A, ('*', parse(Int, s[2:end])))
            elseif c == '/'
                push!(A, ('/', parse(Int, s[2:end])))
            elseif contains(s, "->")
                a, b = parse.(Int, split(s, "->"))
                push!(A, (a, b))
            else
                @assert s ∈ ("oct", "bksp")
                push!(A, s)
            end
        else
            push!(A, x)
        end
    end
    return A
end


### Part 1 ###

# TODO: performance: use IOBuffer?  Or would that just be slower?

@memoize function m_append(scr, x)
    # bug 1: incorrect handling of 0
    scr == 0 && return x
    n = ndigits(scr)
    # bug 7: I multiplied the wrong thing by the order of magnitute
    # bug 8: then i had off by one order of magnitude
    # bug 9: I also had the ndigits one wrong (see below)
    # scr*10^(n) + x
    scr*10^(ndigits(x)) + x
end

@memoize function m_mul(scr, x)
    scr * x
end

@memoize function m_div(scr, x)
    # bug 4: this was hard coded for some reason (3)
    fld(scr, x)
end

@memoize function m_replace(scr, a, b)
    r = 0
    # TODO: is there a convenience method for this?
    for (n, d) in enumerate(digits(scr))
        x = d == a ? b : d
        # bug 6: yet another off-by-order-of-magnitute error
        r += x * 10^(n-1)
    end
    r
end

@memoize function m_oct(scr)
    # TODO: is there a more efficient way?
    # bug 3: this was hard coded for some reason (123)
    parse(Int, string(scr, base=8))
end

@memoize function m_bksp(scr)
    if ndigits(scr) == 1
        return 0
    else
        r = 0
        ds = digits(scr)
        popfirst!(ds)
        for (n, d) in enumerate(ds)
            # bug 2: off by 10
            r += d * 10^(n - 1)
        end
        return r
    end
end

@memoize function dispatch(scr, inst)
    if length(inst) == 2
        a, b = inst
        if a == '*'
            scr = m_mul(scr, b)
        elseif a == '/'
            scr = m_div(scr, b)
        else
            @assert a isa Integer && b isa Integer
            scr = m_replace(scr, a, b)
        end
    else
        if inst isa Integer
            scr = m_append(scr, inst)
        elseif inst == "oct"
            scr = m_oct(scr)
        elseif inst == "bksp"
            scr = m_bksp(scr)
        else
            error("unreachable")
        end
    end
end

function compute(instructions)
    scr = 0
    for inst in instructions
        scr = dispatch(scr, inst)
    end
    return scr
end

function part1(data)
    # println("[9][oct][9]: ", compute([9, "oct", 9]))
    # println("[9][9][oct]: ", compute([9, 9, "oct"]))
    # return 0

    # compute(data)
    A = Set{Int}()
    D = Dict()
    # for instructions in Combinatorics.combinations(data)
    # Generates all ordered instruction sequences of length 0 to 3
    # instructions =
    # println(data)
    # for instructions in Iterators.flatten(with_replacement_combinations(data, k) for k in 0:3)
    for instructions in Iterators.flatten((collect(p) for p in Iterators.product(ntuple(_ -> data, k)...)) for k in 0:3)
        # if instructions == [9, ('/', 2), ('*', 9)]
            # println("ha")
        # end
        r = compute(instructions)
        # println("instructions=$instructions, result=$r")
        push!(A, r)
        if r ∉ keys(D)
            D[r] = instructions
        end
    end

    for (k, v) in sort(OrderedDict(D))
        # println("$k: $v")
    end

    return sum(A)
end


### Part 2 ###

# had to go to Zoë's RAW performance so doing part 2 now

D = Set()

@memoize function dispatch_or_nothing(scr, inst)
    if length(inst) == 2
        a, b = inst
        if a == '*'
            scr′ = m_mul(scr, b)
            if ndigits(scr′) > 4
                # push!(D, inst)
                return scr, false
            end
            scr = scr′
        elseif a == '/'
            scr = m_div(scr, b)
        else
            @assert a isa Integer && b isa Integer
            scr = m_replace(scr, a, b)
        end
    else
        if inst isa Integer
            scr = m_append(scr, inst)
        elseif inst == "oct"
            scr′ = m_oct(scr)
            if ndigits(scr′) > 4
                # push!(D. inst)
                return scr, false
            end
            scr = scr′
        elseif inst == "bksp"
            scr = m_bksp(scr)
        else
            error("unreachable")
        end
    end

    return scr, true
end

function instruction_set_discountable(instructions)
    # first, check if we can quickly discount something
    for i in 1:length(instructions)
        pref = instructions[1:i]

        # If the prefix is known to return a big number and the remaining instructions would only make it blow up further then we can discount it
        if pref ∈ D
            rest = instructions[i+1:end]
            all_blows_up = true
            for r in rest
                if r isa Tuple && r[1] == '*'
                    # this will blow up
                    continue
                elseif r == "oct"
                    # this will also blow up
                    continue
                else
                    # all other cases will not blow up
                    return false
                end
            end
            return true
        end
    end
    return false
end

function compute2(instructions)
    scr = 0
    # instruction_set_discountable(instructions) && return scr

    for inst in instructions
        scr, changed = dispatch_or_nothing(scr, inst)
        # if !changed && instructions ∉ D
            # push!(D, instructions)
        # end
    end
    return scr
end

function _part2(data)
    A = Set{Int}()
    D = Dict()
    all = collect(Iterators.flatten(Iterators.product(ntuple(_ -> data, k)...) for k in Iterators.countfrom(0)))
    @showprogress for instructions in all
        r = compute2(instructions)
        push!(A, r)
        if r ∉ keys(D)
            D[r] = instructions
        end
    end

    for (k, v) in sort(OrderedDict(D))
        # println("$k: $v")
    end

    return sum(A)
end

function compute_answer(instructions)
    # seen = Set()
    Q, seen = Queue{Any}(), Set()

    # Start with the empty instruction set
    push!(Q, [])
    res = 0

    while !isempty(Q)
        i = popfirst!(Q)
        # println(length(Q))
        n = compute2(i)

        if n ∈ seen || ndigits(n) > 4
            continue
        end

        push!(seen, n)
        res += n

        for j in instructions
            push!(Q, [i..., j])
        end
    end

    return res
end

# ah, i realised that there's no use enumerating all sequences of button presses.  The question is about reachable values (i.e., it doesn't matter how we got to n, but what else can we make from it), so we can walk a  graph of reachable numbers.  much smaller search space
function part2(data)
    compute_answer(data)
end


### Main ###

function main()
    data = parse_input("data05.txt")
    # data = parse_input("data05.test.txt")
    # println(data)

    # Part 1
    part1_solution = part1(data)
    @assert part1_solution == 22560
    println("Part 1: $part1_solution")

    # Part 2
    part2_solution = part2(data)
    @assert part2_solution == 38494475
    println("Part 2: $part2_solution")
end

main()
