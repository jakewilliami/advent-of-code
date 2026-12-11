# Today was a relatively simple and fun problem.  We were given a list of instructions
# (equations) that modified a register, called "acc" (accumulator).  Some of the instructions
# were plain, such as:
#   acc = acc + 69
#   acc = 420 - acc
#
# Others were conditional on the value of the register, such as:
#   acc = acc + 34 if acc < 35
#
# I realised that every computation in any instruction can be written in the form:
#   f(a) = sa + c
#
# Because the following are equivalent:
#   acc = 420 - acc
#   acc = -1*acc + 420
#
# This simplifies the structure of the data.
#
# In part 1, we are asked to simulate the instruction set, starting with the register value
# 2026.  This is very trivial.
#
# Part 2 was slightly more difficult; we are asked to find (and count) all initial values
# for which applying the instruction set returns the number 2026.  Rather than searching
# over an unbounded domain, we work backwards through the programme, computing the "preimage"
# of the desired accumulator value under each instruction.  The preimages can be
# represented exactly as unions of integer intervals.  We consolidate overlapping and
# adjacent intervals at each step to avoid redundant or repeated computation.


### Parse Input ###

struct Condition
    cmp::Union{typeof(<), typeof(>)}
    Y::Int
end

struct Instruction
    s::Bool
    c::Int
    cond::Union{Condition, Nothing}
end

const INSTRUCTION_PAT =
    r"^acc = (?:acc \+ (-?\d+)|(-?\d+) - acc)(?: if acc ([<>]) (-?\d+))?$"

function parse_instruction(r::AbstractString)
    m = match(INSTRUCTION_PAT, strip(r))
    isnothing(m) && error("Invalid instruction: $r")

    a, b, cmp, y = m.captures

    # Every line of the input can be written as
    #   f(a) = sa + c, s ∈ {-1, 1}, c ∈ ℤ.
    #
    # s represents the sign of the coefficient of a, so if the input is written as
    #   acc = c - acc
    # We can rewrite it as
    #   acc = -acc + c
    s = !isnothing(a)
    c = parse(Int, s ? a : b)

    cond = isnothing(cmp) ? nothing :
        Condition(cmp == "<" ? (<) : (>), parse(Int, y))

    return Instruction(s, c, cond)
end

parse_input(input_file::String) =
    Instruction[parse_instruction(l) for l in eachline(input_file)]


### Part 1 ###

# We represent the sign of the accumulator's coefficient as a boolean, since it can only
# take two values.
#
# However, that means we need a mapping from boolean to sign modifier:
#   true ⟼ 1
#   false ⟼ -1
bipolar(s::Bool) = 2s - 1

# Apply the instruction to the accumulator register
function apply(acc::Int, p::Instruction)
    if isnothing(p.cond) || p.cond.cmp(acc, p.cond.Y)
        return bipolar(p.s) * acc + p.c
    end

    return acc
end

part1(data::Vector{Instruction}) = foldl(apply, data; init = 2026)


### Part 2 ###

# We need to compute the "preimage" of the function.
#
# For a function f and a set of output values S, the *preimage* is the set of all inputs
# a where f(a) is in S.
#
# This is required as we know the desired output (2026) but must determine all possible
# inputs that produce it.
#
# Because the possible inputs of each instruction are the possible outputs of the preceding
# instruction, we can work backwards to recover all valid initial inputs that would produce
# the required output.
#
# https://en.wikipedia.org/wiki/Image_(mathematics)
function preimage(Rs::Vector{UnitRange{Int}}, p::Instruction)
    # Store the ranges of a such that f(a) ∈ S
    out = UnitRange{Int}[]

    for r in Rs
        lo, hi = extrema(r)

        # Invert the transformation, initially ignoring any condition:
        #   f(a) = s*a + c
        #      a = s*(f(a) - c)
        #
        # Use minmax as a negative coefficient reverses the endpoints of the range
        s = bipolar(p.s)
        a_lo, a_hi = minmax(s*(lo - p.c), s*(hi - p.c))

        # For conditional instructions, consider two possible cases:
        #   1. The condition is satisfied and the instruction is executed; or
        #   2. The condition is not satisfied and the accumulator is unchanged.
        #
        # Assuming the condition is satisfied, we restrict the inverted range to inputs
        # for which the instruction would be applied.
        #
        # If the condition is *not* satisfied (in the second case), we ristrict the original
        # range to inputs for which the accumulator would remain unchanged.
        if !isnothing(p.cond)
            Y, cmp = p.cond.Y, p.cond.cmp

            if cmp == <
                a_hi = min(a_hi, Y - 1)
                push!(out, max(lo, Y):hi)
            elseif cmp == >
                a_lo = max(a_lo, Y + 1)
                push!(out, lo:min(hi, Y))
            else
                error("Unhandled condition comparison operator '$cmp'")
            end
        end

        # Include the preimage of the executed instruction
        push!(out, a_lo:a_hi)
    end

    # Discard ranges containing no valid inputs
    return filter!(!isempty, out)
end

# Adapted from:
#   github.com/jakewilliami/advent-of-code/blob/378e8f4a/2025/day05/day05.jl#L79-L117
function consolidate_ranges!(Rs::Vector{UnitRange{Int}})
    isempty(Rs) && return Rs

    # NOTE: this was slow in previous versions of Julia:
    #   github.com/JuliaLang/julia/issues/60334
    sort!(Rs; by=first)

    i = 1
    for j in 2:length(Rs)
        r₁, r₂ = Rs[i], Rs[j]

        # Since the ranges are sorted by their starting endpoints, two ranges overlap
        # if the first ends meet at or after the start of the second.
        #
        # We also consolidate adjacent ranges, hence the addition of 1.
        if (last(r₁) + 1) >= first(r₂)
            # Extend the current range to encompass both ranges
            Rs[i] = first(r₁):max(last(r₁), last(r₂))
        else
            # The ranges are disjoint; advance to the next range
            i += 1
            Rs[i] = r₂
        end
    end

    return resize!(Rs, i)
end

function part2(data::Vector{Instruction})
    # Compute successive preimages in reverse instruction order, consolidating the
    # resulting ranges at each step
    Rs = foldr(
        (p, Rs) -> consolidate_ranges!(preimage(Rs, p)),
        data; init = UnitRange{Int}[2026:2026]
    )

    return sum(length, Rs; init = 0)
end


### Main ###

function main()
    data = parse_input("data11.txt")

    # Part 1
    part1_solution = part1(data)
    @assert part1_solution == 3154962
    println("Part 1: $part1_solution")

    # Part 2
    part2_solution = part2(data)
    @assert part2_solution == 151590503417750
    println("Part 2: $part2_solution")
end

main()
