# The input we are given are various pieces of information about named locations in
# Cartesian space, ℝ².  Some of these pieces of information are absolution positions
# (e.g., A is at (x, y)).  Some are relative positions (e.g., B is (δx, δy) from A).
# And some are between two positions (e.g., C is between A and B).
#
# Part 1 asks us to find the position (index) of the location called "SHOVEL".  I got
# a little carried away immediately rushing in and trying to construct the full grid,
# until I read the line: "the Elf warns you to be careful; there are a lot of extra
# unrelated instructions in there for non-shovel things"...  After I read this, I
# realised that it's a very straight-forward recursive problem: resolve "SHOVEL" by
# resolving every piece of information that "SHOVEL" depends on.  Continue until you
# have the full amount of information required to calculate the position of "SHOVEL".
# Similar to day 5, I utilised multiple dispatch to simply resolve different pieces
# of information.
#   <github.com/jakewilliami/advent-of-code/blob/2b9bcd8d/2026/day05/day05.jl#L93-L134>
#
# Part 2 states "they buried it under a giant X.  Check your location instructions again."
# I took this to mean that if you looked at the "segments" (or lines) that two pairs
# of coordinates formed, they would form a "giant" X in the grid, and no other line
# overlapped.  But none of the coordinates looked particularly square, so I figured it
# wouldn't be a perfect "X".  So I implemented the algorithm to check if two lines are
# intersecting:
#   <github.com/jakewilliami/advent-of-code/blob/2b9bcd8d/2021/day05/day05.rs#L241-L290>
#
# Unfortunately, I realised much later (after I got *many* intersecting lines) that this
# was not what the problem requires.  However, I was not the only one to make this mistake:
#   <youtube.com/watch?v=13P8yfw_AVc>
#
# After I left that idea, I realised that the key "X" was indeed in the puzzle input
# (it was not in the test input which is what confused me).  However, it was not
# trivial to resolve its position using the same idea in part 1.  It became clear
# that there was enough information but we need to do linear contraints programming.
# This is quite straightforward too, and like part 1, I was able to use multiple dispatch
# to make the solution clearer.

using JuMP, HiGHS


### Parse Input ###

abstract type Position end
const Index = CartesianIndex{2}
const Positions = Vector{<:Position}

struct AbsolutePosition <: Position
    id::String
    pos::Index
end

struct RelativePosition <: Position
    id::String
    rel::String
    δ::Index
end

struct BetweenPosition <: Position
    id::String
    surrounding::Set{String}
    BetweenPosition(id::String, a::String, b::String) =
        new(id, Set{String}((a, b)))
end

const ABSOLUTE_PAT = r"^([A-Z]+) is at ([+-]?\d+),([+-]?\d+)$"
const RELATIVE_PAT = r"^([A-Z]+) is ([+-]?\d+),([+-]?\d+) from ([A-Z]+)$"
const BETWEEN_PAT = r"^([A-Z]+) is between ([A-Z]+) and ([A-Z]+)$"

function parse_position(s::AbstractString)
    # Absolute position
    #   A is at 10606,13707
    m = match(ABSOLUTE_PAT, s)
    if !isnothing(m)
        k, sa, sb = String.(m.captures)
        a, b = parse.(Int, (sa, sb))
        return AbsolutePosition(k, Index(a, b))
    end

    # Relative position
    #   G is +0,-0 from H
    m = match(RELATIVE_PAT, s)
    if !isnothing(m)
        k, sa, sb, rel = String.(m.captures)
        a, b = parse.(Int, (sa, sb))
        return RelativePosition(k, rel, Index(a, b))
    end

    # Between position
    #   D is between E and B
    m = match(BETWEEN_PAT, s)
    if !isnothing(m)
        k, a, b = String.(m.captures)
        return BetweenPosition(k, a, b)
    end

    error("Unhandled position: $(repr(s))")
end

function parse_input(input_file::String)
    P = Position[]

    for line in eachline(input_file)
        position = parse_position(strip(line))
        push!(P, position)
    end

    return P
end


### Part 1 ###

resolve(p::AbsolutePosition, P::Positions, D::Dict{String, Index}) = p.pos

function resolve(p::RelativePosition, P::Positions, D::Dict{String, Index})
    i = resolve(p.rel, P, D)
    isnothing(i) && return nothing
    return i + p.δ
end

halfway(x::Index, y::Index) = Index((Tuple(x) .+ Tuple(y)) .÷ 2)

function resolve(p::BetweenPosition, P::Positions, D::Dict{String, Index})
    a, b = (resolve(k, P, D) for k in p.surrounding)
    (isnothing(a) || isnothing(b)) && return nothing
    return halfway(a, b)
end

function resolve(
    x::AbstractString,
    P::Positions,
    D::Dict{String, Index} = Dict{String, Index}(),
)
    # Check previously resolved positions
    haskey(D, x) && return D[x]

    # Resolve applicable positions
    for p in P
        p.id == x || continue

        i = resolve(p, P, D)
        if !isnothing(i)
            D[x] = i
            return i
        end
    end

    # Can't yet find
    return nothing
end

function part1(data::Positions)
    i = resolve("SHOVEL", data)
    return join(Tuple(i), ',')
end


### Part 2 ###

ids(p::AbsolutePosition) = (p.id,)
ids(p::RelativePosition) = (p.id, p.rel)
ids(p::BetweenPosition) = (p.id, p.surrounding...)

collate_names(P::Positions) =
    unique(k for i in P for k in ids(i))

function constrain!(m::Model, P, p::AbsolutePosition, dims)
    for (i, d) in enumerate(dims)
        @constraint(m, P[p.id, d] == Tuple(p.pos)[i])
    end
end

function constrain!(m::Model, P, p::RelativePosition, dims)
    for (i, d) in enumerate(dims)
        @constraint(m, P[p.id, d] - P[p.rel, d] == Tuple(p.δ)[i])
    end
end

function constrain!(m::Model, P, p::BetweenPosition, dims)
    for d in dims
        # NOTE: length should always be equal to 2
        @constraint(
            m,
            length(p.surrounding) * P[p.id, d] ==
                sum(P[k, d] for k in p.surrounding)
        )
    end
end

function solve(target::AbstractString, data::Positions)
    names = collate_names(data)
    dims = (:y, :x)

    m = Model(HiGHS.Optimizer)
    set_silent(m)

    # Each location is an unrestricted point in ℝ²
    # NOTE: some of these may even have too little information to use, but they are
    # in the hypothetical plane so we add them anyway
    @variable(m, P[names, dims])

    # Apply the location instructions as linear constraints
    for i in data
        constrain!(m, P, i, dims)
    end

    optimize!(m)
    assert_is_solved_and_feasible(m)

    optimize!(m)
    x = round.(Int, value.(P[target, :]))
    return Index(x...)
end

function part2(data::Positions)
    i = solve("X", data)
    return join(Tuple(i), ',')
end


### Main ###

function main()
    data = parse_input("data07.txt")

    # Part 1
    part1_solution = part1(data)
    @assert part1_solution == "14381,17240"
    println("Part 1: $part1_solution")

    # Part 2
    part2_solution = part2(data)
    @assert part2_solution == "13215,14202"
    println("Part 2: $part2_solution")
end

main()
