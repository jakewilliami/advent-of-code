# We were given a list of instructions that pertained to buttons on a microwave.
# Pressing a button would do a specific operation.
#
# The first part of the problem wanted us to compute all the different results
# from up to three button presses on the microwave.  Part two naturally asks
# us to do this for arbitrarily many button presses.
#
# The problem statement was simple, but I tool a while to parse the input and
# correctly handle each operation.  I had many bugs in my original implementation
# for part 1, like off-by-an-order-of-magnitude errors and such.  However, I
# finally managed to get that done.
#
# I took a break before doing part 2 as I went to see Z's RAW performance.  The
# critical realisation I made is that there is no use enumerating all sequences
# of button presses.  The question is about the reachable values, so it doesn't
# matter how we got to any given number n (indeed, there may be multiple ways).
# it only matters that we got there, and we must ask what else can we make from it.
# So we can walk a graph of reachable numbers (BFS).  Much smaller search space.
# Although my initial solution for part 2 was very slow (took a few minutes to
# finish), I cleaned up the solution and it's much faster now.

using Base.Iterators
using DataStructures


### Parse Input ###

@enum Operation begin
    Append
    Mul
    Div
    Substitute
    Octal
    Del
end

struct Instruction
    op::Operation
    val::Union{Int, Pair{Int, Int}, Nothing}
end
Instruction(op::Operation) = Instruction(op, nothing)

const Screen = Int

function parse_input(input_file::String)
    instructions = Instruction[]

    for inst in eachsplit(readchomp(input_file))
        @assert startswith(inst, '[') && endswith(inst, ']')
        inst = inst[2:(end - 1)]

        if all(isdigit, inst)
            # Case 1: append
            val = parse(Int, inst)
            push!(instructions, Instruction(Append, val))
        elseif inst[1] == '*'
            # Case 2: multiply
            inst = inst[2:end]
            @assert all(isdigit, inst)
            val = parse(Int, inst)
            push!(instructions, Instruction(Mul, val))
        elseif inst[1] == '/'
            # Case 3: divide
            inst = inst[2:end]
            @assert all(isdigit, inst)
            val = parse(Int, inst)
            push!(instructions, Instruction(Div, val))
        elseif contains(inst, "->")
            # Case 4: substitute
            parts = split(inst, "->")
            @assert length(parts) == 2
            @assert all(isdigit, parts[1]) && all(isdigit, parts[2])
            a, b = parse.(Int, parts)
            val = a => b
            push!(instructions, Instruction(Substitute, val))
        elseif inst == "oct"
            # Case 5: octal
            push!(instructions, Instruction(Octal))
        elseif inst == "bksp"
            # Case 6: delete/backspace
            push!(instructions, Instruction(Del))
        else
            error("Unhandled instruction $(repr(inst))")
        end
    end

    return instructions
end


### Computer (Microwave) ###

# Generic apply function to apply operation to screen by dispatching
apply(scr::Screen, inst::Instruction) =
    apply(scr, Val(inst.op), inst.val)

# Specific implementations based on operator
apply(scr::Screen, ::Val{Append}, x::Int) =
    scr * 10^(ndigits(x)) + x
apply(scr::Screen, ::Val{Mul}, x::Int) = scr * x
apply(scr::Screen, ::Val{Div}, x::Int) = scr ÷ x

function apply(scr::Screen, ::Val{Substitute}, x::Pair{Int, Int})
    a, b = x

    # If the screen is the initial screen, we can do a trivial substitution
    # if needed
    scr == 0 && return a == 0 ? b : 0

    r, m = 0, 1

    while scr > 0
        scr, d = divrem(scr, 10)
        r += (d == a ? b : d) * m
        m *= 10
    end

    return r
end

# Manual octal conversion for efficiency
function apply(scr::Screen, ::Val{Octal}, ::Nothing)
    r, m = 0, 1

    while scr > 0
        scr, d = divrem(scr, 8)
        r += d * m
        m *= 10
    end

    return r
end

apply(scr::Screen, ::Val{Del}, ::Nothing) = scr ÷ 10


### Part 1 ###

apply(instructions::Vector{Instruction}) =
    foldl(apply, instructions; init = 0)

function part1(data::Vector{Instruction})
    # All sequences of exactly k presses
    button_seqs(buttons::Vector{Instruction}, k::Int) =
        (collect(Instruction, p) for p in Iterators.product(ntuple(_ -> buttons, k)...))

    # All sequences of at most n presses
    button_seqs_upto(buttons::Vector{Instruction}, n::Int) =
        Iterators.flatten(button_seqs(buttons, k) for k in 0:n)

    # Collate all unique values after button sequences
    A = Set{Int}()

    for instructions in button_seqs_upto(data, 3)
        r = apply(instructions)
        push!(A, r)
    end

    return sum(A)
end


### Part 2 ###

function part2(data::Vector{Instruction})
    Q, seen = Queue{Vector{Instruction}}(), Set{Int}()
    r = 0

    # Start with the empty instruction set
    push!(Q, Instruction[])

    while !isempty(Q)
        i = popfirst!(Q)
        n = apply(i)

        if n ∈ seen || ndigits(n) > 4
            continue
        end

        push!(seen, n)
        r += n

        for j in data
            push!(Q, Instruction[i..., j])
        end
    end

    return r
end


### Main ###

function main()
    data = parse_input("data05.txt")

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
