# We are given a list of sequences of colours (red (r), orange (o), etc.).  Some of
# these are wildcards, represented with the question mark, ?.
#
# In part 1, for each sequence of colours, we have to find the shortest prefix
# substring of the sequence such that repeating that prefix for the length of the
# sequence produces the original sequence, accounting for wildcards.
#
# I did this part very inefficiently (∼15 seconds), and it took me a while to figure
# out.  (I might be washed?)  For each sequence, I actually just computed all possible
# combinations of wildcards and found the one that works overall with the shortest
# prefix.
#
# In part 2, we then had to join the sequences into one long line.  I had fallen into
# their trap; I could not find all permutations.  However, remarkably, I realised that
# you don't actually need to know what the wildcards are (in the sequence), you just
# need to ensure that whatever prefix is selected fits.
#
# I technically had a bug in my implementation of part 2, as there is some nuance
# when you have wildcards in the prefix.  However, my technically buggy solution
# for part 2 worked on my puzzle input to produce the right answer!  It should
# be correct now.


### Parse Input ###

parse_input(input_file::String) = strip.(readlines(input_file))


### Part 1 ###

# Replace wildcards in a string with the characters in t, in order
function apply_wildcards!(io::IOBuffer, s::AbstractString, t::NTuple{N, Char}) where {N}
    @assert count(==('?'), s) == length(t)
    t = collect(t)

    for  c in s
        print(io, c == '?' ? popfirst!(t) : c)
    end

    return String(take!(io))
end

# Check if repeating s[1:n] reproduces the original string
function is_repeating_substring(s::String, n::Int)
    for i in (n + 1):length(s)
        s[i] == s[i - n] || return false
    end

    return true
end

# Find the shortest repeating substring in the string and calculate its length
function shortest_repeating_prefix(s::AbstractString, best::Int)
    # There is no point searching beyond the best .  Small optimisation; saves
    # ∼5 seconds.
    for i in 1:(best - 1)
        is_repeating_substring(s, i) && return length(s[1:i])
    end

    return nothing
end

# Given the string, compute all permutations of wildcards and find the best
# substitute for the wildcards such that a repeating prefix completes the
# full string in as few characters as possible.
#
# This functino is exhaustive and slow.
function find_best_substitute(s)
    io = IOBuffer()

    # Best prefix length (as shortest prefix indicates largest savings)
    best = length(s)

    # Calculate all permutations of wildcards
    for t in Iterators.product(Iterators.repeated("roygbv", count(==('?'), s))...)
        s′ = apply_wildcards!(io, s, t)

        # For this substitution of wildcards, find the shortest repeating prefix,
        # and if this is better than our current best, update that
        p = shortest_repeating_prefix(s′, best)
        best = isnothing(p) ? best : p
    end

    return best
end

part1(data::Vector{<:AbstractString}) =
    sum(find_best_substitute(s) for s in data)


### Part 2 ###

# Check that a repeating sequence of substring `ss` reproduces `s`, with
# possible wild cards
function check_substring_completes(s, ss)
    @assert startswith(s, ss)
    n = length(ss)

    # The first n characters are the prefix itself, so check from n + 1 onwards
    for i in (n + 1):length(s)
        c = s[i]

        # A wildcard can match anything
        c == '?' && continue

        # The prefix character that would produce position i
        j = mod1(i, n)
        c_pre = ss[j]

        # If there is a wildcard in the *prefix*, this is a little trickier to
        # handle.  The prefix doesn't know what needs to be in this position, but
        # we do know that it must be the same at every "cycle" of the repeating
        # prefix.  That is, at positions k + 1n, k + 2n, ..., the characters
        # must be the same.  In doing this, we are effectively filling in
        # information about the prefix with the first known colour at its
        # period later on in the full string.
        if c_pre == '?'
            for k in (j + n):n:i
                c′ = s[k]
                if c′ != '?'
                    c_pre = c′
                    break
                end
            end
        end

        # If the characters don't match here then the prefix does not give the
        # full string, so we can return false here
        c == c_pre || return false
    end

    return true
end

function part2(data)
    # The input is now one long line
    s = join(data)

    # Find the first substring that completes the full string, looking for
    # shortest first
    for n in 1:length(s)
        check_substring_completes(s, s[1:n]) &&
            return n
    end

    error("Probably unreachable")
end


### Main ###

function main()
    data = parse_input("data04.txt")

    # Part 1
    part1_solution = part1(data)
    @assert part1_solution == 8117
    println("Part 1: $part1_solution")

    # Part 2
    part2_solution = part2(data)
    @assert part2_solution == 1898
    println("Part 2: $part2_solution")
end

main()
