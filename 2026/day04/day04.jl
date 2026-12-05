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
# prefix.  I have since updated part 1 to use the "clever" method used in part 2.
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

# Using ideas from my solution for part 2, for each string, find the shortest prefix
# substring of the sequence that repeats to reproduce the given string.  Add together
# the number of instructions in each prefix.
#
# My initial part 1 solution was far worse.  Read at your own peril:
#   <github.com/jakewilliami/advent-of-code/blob/353ce82/2026/day04/day04.jl#L29-L88>
part1(data) = sum(best_instruction_count(s) for s in data)


### Part 2 ###

# Check that a repeating sequence of substring `ss` reproduces `s`, with
# possible wild cards
function check_substring_completes(s::AbstractString, ss::AbstractString)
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

# Find the shortest substring prefix of `s` that repeats to reproduce `s`. Returns
# the length of that prefix
function best_instruction_count(s)
    for n in 1:length(s)
        ss = s[1:n]
        check_substring_completes(s, ss) &&
            return n
    end

    error("Probably unreachable")
end

function part2(data::Vector{<:AbstractString})
    # The input is now one long line
    s = join(data)
    return best_instruction_count(s)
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
