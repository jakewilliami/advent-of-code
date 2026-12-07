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
using JuMP
using HiGHS


### Parse Input ###

const Index = CartesianIndex{2}

function parse_input(input_file::String)
    # M = readlines_into_char_matrix(input_file)
    # S = strip(read(input_file, String))
    L = strip.(readlines(input_file))
    # L = get_integers.(L)

    D = Dict()
    O = Dict()
    B = Dict()
    for l in L
        parts = split(l)
        k = parts[1]
        if contains(l, "is at")
            # A is at 10606,13707
            spos = parts[end]
            a, b = parse.(Int, split(spos, ','))
            k ∈ keys(D) && error("ruh roh")
            D[k] = Index(a, b)
        elseif contains(l, "is between")
            # D is between E and B
            a, b = parts[end-2], parts[end]
            # k ∈ keys(B) && error("ruh roh, $k is already in B ($(B[k]))")
            if haskey(B, k)
                push!(B[k], (a, b))
            else
                B[k] = [(a, b)]
            end
        elseif contains(l, "is") && contains(l, "from")
            # G is +0,-0 from H
            ref = parts[end]
            a, b = parse.(Int, split(parts[end-2], ','))
            # k ∈ keys(O) && error("ruh roh")
            if haskey(O, k)
                push!(O[k], (Index(a, b), ref))
            else
                O[k] = [(Index(a, b), ref)]
            end
        else
            error("unhandled")
        end
    end

    return D, O, B
end


### Part 1 ###

halfway(x::Index, y::Index) = Index((Tuple(x) .+ Tuple(y)) .÷ 2)

function build_graph(D, O, B)
    G = Dict()

    # First we add the known positions
    for (k, v) in D
        G[k] = v
    end

    # Then we add trivial offsets
    for (k, V) in O
        δ, k′ = V[1]
        G[k] = G[k′] + δ

        if length(V) > 1
            @assert all(G[k] == G[k′′] + δ′ for (δ′, k′′) in V[2:end])
        end
    end

    # Finally we add halfway points
    for (k, V) in B
        x, y = V[1]
        G[k] = halfway(G[x], G[y])

        if length(V) > 1
            @assert all(G[k] == halfway(G[x′], G[y′]) for (x′, y′) in V[2:end])
        end
    end

    G
end

function resolve(x, D, O, B)
    # first we check known positions
    # todo: update this as we go along
    for (k, v) in D
        if k == x
            return v
        end
    end

    # Then we check offsets
    for (k, V) in O
        if k == x
            for (δ, k′) in V
                p = resolve(k′, D, O, B)
                if !isnothing(p)
                    D[k] = p + δ
                    return D[k]
                end
            end
        end
    end

    # Then we check halfway points
    for (k, V) in B
        if k == x
            for (x, y) in V
                px, py = resolve(x, D, O, B), resolve(y, D, O, B)
                if !isnothing(px) && !isnothing(py)
                    D[k] = halfway(px, py)
                    return D[k]
                end
            end
        end
    end

    # Can't yet find
    return nothing
end

function find_shovel(D, O, B)
    Q, seen = Queue{Any}(), Set()

end

function part1(data)
    D, O, B = data
    # immediately overcomplicated it until I read "the Elf warns you to be careful; there are a lot of extra unrelated instructions in there for non-shovel things" lol
    # simple recursion wins again
    # build_graph(D, O, B)

    # find_shovel(D, O, B)
    resolve("SHOVEL", copy(D), O, B)
end


### Part 2 ###

# https://github.com/jakewilliami/advent-of-code/blob/2b9bcd8d1df65e432338cfe39807f78ce2413435/2021/day05/day05.rs#L229C1-L239C2
function orientation(p, q, r)
    py, px = p.I
    qy, qx = q.I
    ry, rx = r.I
    x = (qy - py) * (rx - qx)
    y = (qx - px) * (ry - qy)
    z = x - y

    if z < 0
        # anticlockwise
        return -1
    elseif z > 0
        # clockwise
        return 1
    elseif z == 0
        return 0
    else
        error("unreachable")
    end
end

# https://github.com/jakewilliami/advent-of-code/blob/2b9bcd8d1df65e432338cfe39807f78ce2413435/2021/day05/day05.rs#L215C1-L220C2
function on_segment(p, q, r)
    py, px = p.I
    qy, qx = q.I
    ry, rx = r.I
    qx <= max(px, rx) && qx >= min(px, rx) && qy <= max(py, ry) && qy >= min(py, ry)
end

# https://github.com/jakewilliami/advent-of-code/blob/2b9bcd8d1df65e432338cfe39807f78ce2413435/2021/day05/day05.rs#L242
function line_intersects(l1, l2)
    p1, q1 = l1
    p2, q2 = l2

    o1 = orientation(p1, q1, p2)
    o2 = orientation(p1, q1, q2)
    o3 = orientation(p2, q2, p1)
    o4 = orientation(p2, q2, q1)

    if (o1 != o2) && (o3 != o4)
        return true
    end

    if o1 == 0 && on_segment(p1, p2, q1)
        return true
    end

    if o2 == 0 && on_segment(p1, q2, q1)
        return true
    end

    if o3 == 0 && on_segment(p2, p1, q2)
        return true
    end

    if o4 == 0 && on_segment(p2, q1, q2)
        return true
    end

    return false
end

function collate_points(D, O, B)
    P = Dict()

    # direct
    for (k, _) in D
        p = resolve(k, D, O, B)
        if !isnothing(p)
            P[k] = p
        end
    end

    # offsets
    for (k, _) in O
        p = resolve(k, D, O, B)
        if !isnothing(p)
            P[k] = p
        end
    end

    # halfway points
    for (k, _) in B
        p = resolve(k, D, O, B)
        if !isnothing(p)
            P[k] = p
        end
    end

    return P
end

function intersection_point(l1, l2)
    p1, q1 = l1
    p2, q2 = l2
    r = q1.I .- p1.I
    s = q2.I .- p2.I
    denom = r[1]*s[2] - r[2]*s[1]
    # parallel/collinear: no single point
    denom == 0 && return nothing
    d = p2.I .- p1.I
    t = (d[1]*s[2] - d[2]*s[1]) / denom
    return p1.I .+ t .* r          # (y, x)
end

function _part2(data)
    # Oh god lol, do I have to draw this on a grid to find out which lines draw an x??
    # no i don't think so...

    # find points
    D, O, B = data
    P = collate_points(D, O, B)
    # return P

    return resolve("X", D, O, B)

    # return resolve("Y", D, O, B)  + Index(-2,+8)
    # for kp1 in keys(P), kq1 in keys(P), kp2 in keys(P), kq2 in keys(P)
        # all need to be distinct
        # if kp1 == kq1 || kp1 == kp2 || kp1 == kq2 || kq1 == kp2 || kq1 == kq2 || kp2 == kq2
            # continue
        # end
    # end

    # println(P)
    names = collect(keys(P))
    pairs = [
        p
        for (a, b, c, d) in combinations(names, 4)
            for p in (
                ((a, b), (c, d)),
                ((a, c), (b, d)),
                ((a, d), (b, c)),
            )
    ]




    # names = collect(keys(P))
    # segs = collect(combinations(names, 2))

    @show (length(P))
    @show (length(unique(P)))
    @show (length(pairs))
    @show (length(unique(pairs)))

    for (s1, s2) in pairs
        # println((s1, s2))
        # segments that share an endpoint trivially intercept
        # any(in(s2), s1) && continue
        # (s1[1] in s2 || s1[2] in s2) && continue

        kp1, kq1 = s1
        kp2, kq2 = s2
        l1 = (P[kp1], P[kq1])
        l2 = (P[kp2], P[kq2])

        if line_intersects(l1, l2)
            println("$(s1[1]) -- $(s1[2]) intersects $(s2[1]) -- $(s2[2])")
        end
    end
    return

    for (k1, k2, k3, k4) in combinations(P, 3)
        l1 = (p1, q1)
        l2 = (p2, q2)
        if line_intersects(l1, l2)
            println("intersects $(intersection_point(l1, l2))")
        end
    end
end

function collate_names(D, O, B)
    # Collect all location names, including undefined references
    names = Set{String}(keys(D))

    for (k, V) in O, (_, ref) in V
        push!(names, k, ref)
    end

    for (k, V) in B, (a, b) in V
        push!(names, k, a, b)
    end

    collect(names)
end

function solve(target, D, O, B)
    # Collect all location names, including undefined references
    # TODO: is this sufficient?  I don't think it is.  But we can change it in future
    names = collate_names(D, O, B)

    # https://github.com/jakewilliami/advent-of-code/blob/2b9bcd8d1df65e432338cfe39807f78ce2413435/2025/day10/day10.jl#L143
    m = Model(HiGHS.Optimizer)
    set_silent(m)

    # Two unrestricted coordinates per dimension (ℝ²)
    dims = [:y, :x]
    @variable(m, P[names, dims])

    # Known positions
    for (k, p) in D
        for (i, d) in enumerate(dims)
            @constraint(m, P[k, d] == Tuple(p)[i])
        end
    end

    # Offsets
    for (k, V) in O
        for (δ, ref) in V
            for (i, d) in enumerate(dims)
                @constraint(m, P[k, d] - P[ref, d] == Tuple(δ)[i])
            end
        end
    end

    # Halfway points
    for (k, V) in B
        for (a, b) in V
            for d in dims
                @constraint(m, 2P[k, d] == P[a, d] + P[b, d])
            end
        end
    end

    optimize!(m)
    x = round.(Int, value.(P[target, :]))
    return Index(x...)
end

function part2(data)
    # I actually think I need to solve linear equations??
    D, O, B = data
    solve("X", D, O, B)
end


### Main ###

function main()
    data = parse_input("data07.txt")
    # data = parse_input("data07.test.txt")
    # println(data)

    # Part 1
    part1_solution = part1(data)
    @assert part1_solution == Index(14381, 17240)
    println("Part 1: $part1_solution")

    # Part 2
    part2_solution = part2(data)
    @assert part2_solution == Index(13215,14202)
    println("Part 2: $part2_solution")
end

main()
