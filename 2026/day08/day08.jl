# We are given some information about a password, and an algorithm to construct
# it.  Based on a seed phrase, we can produce an arbitrarily long password.
#
# In part 1 of the problem, we are asked to find the value of the password at
# some small n (position in the generated string).  We can simply simulate the
# algorithm.
#
# For part 2, we were given a large value of n, so we couldn't possibly generate
# the password.  What we had to do, for each position of the password we need to
# know, is work backwards from there until we find the original character that
# was copied from the seed phrase.  This allows us to (relatively efficiently)
# compute an arbitrary character in the password without greedily generating it.
#
# This video helped me understand what to do with the clever algorithm used for
# part 2:
#   <youtube.com/watch?v=EGcpW8mYnv0>


### Parse Input ###

mutable struct Span
    start::Int
    len::Int
end

mutable struct PasswordBuilder
    seed::String
    span::Span
end

function parse_input(input_file::String)
    L = strip.(readlines(input_file))
    @assert length(L) == 3

    seed = chopprefix(popfirst!(L), "Seed: ")
    start = parse(Int, chopprefix(popfirst!(L), "Password start: "))
    len = parse(Int, chopprefix(popfirst!(L), "Password length: "))

    return PasswordBuilder(seed, Span(start, len))
end


### Part 1 ###

# Make Span iterable
Base.length(s::Span) = s.len
Base.first(s::Span) = s.start
Base.last(s::Span) = s.start + s.len - 1
Base.iterate(s::Span, state...) = iterate(first(s):last(s), state...)
Base.eltype(::Type{Span}) = Int

# Define read on IOBuffer across Span
function Base.read(io::IOBuffer, span::Span)
    # NOTE: IOBuffers seeks are 0-indexed
    seek(io, span.start - 1)
    return read(io, span.len)
end

# Apply the password generation algorithm and resolve the password:
#
# On each step N (starting with N = 1), find the N letters that start from the Nth
# letter in the string, and copy those letters in the reverse order to the end of
# the string.
function resolve(pb::PasswordBuilder)
    io = IOBuffer()
    print(io, pb.seed)
    n = length(pb.seed)

    for N in Iterators.countfrom(1)
        # Step N reads N letters starting at the Nth letter
        s = read(io, Span(N, N))
        seekend(io)
        write(io, reverse(s))
        n += N
        n >= last(pb.span) && break
    end

    return join(Char.(read(io, pb.span)))
end

part1(data::PasswordBuilder) = resolve(data)


### Part 2 ###

# Get the character at the pth position of the infinitely extended password.
#
# Every character after the seed is a copy of an earlier character, so we can work
# out which earlier position p was copied from, and repeat that until we get the
# original character in the seed.  This doesn't actually take too many iterations to
# collapse to a single character.
#
# [Design choice] Instead of calling this `char_at`, I could have made the builder
# struct indexable, but I think that would be misleading.  Would look great syntact-
# ically though!
function char_at(pb::PasswordBuilder, n::Int)
    L = length(pb.seed)

    # Base case: p is in the seed
    n <= L && return pb.seed[n]

    # After step N, the string has L + N(N + 1)/2 characters (binomial(N + 1, 2))
    # q is the position within the *appended* part.
    #
    # For example:
    #                    v n = 12, q = 7
    #   abcde | a cb edc caed ...
    #   seed  | 1 2  3   4    ...
    q = n - L

    # To find the step N that wrote q, we find the smallest N such that
    #   N(N + 1)/2 >= q
    #
    # We can do this using binary search.  I'm sure there are also cleverer
    # algebraic ways of doing this.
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

    # Step N added N characters to the string.  We need to know which of these
    # is the kth.
    #
    # Before step N started, steps 1 to N - 1 had added 1 + 2 + ... + (N - 1)
    # = (N - 1)N/2 characters, so k is the difference between q and that value.
    #
    # For example, if q = 7 and it is in the 4th iteration of the algorithm,
    # then steps 1--3 added 1 + 2 + 3 = 6 characters, which means 7 - 6 = 1, so
    # q = 7 is the first character that step 4 added.  We call this number k.
    k = q - (N - 1) * N ÷ 2

    # Step N copied positions N:(2N - 1) and appends them in reverse order so the
    # 1st character it added came from position 2N - 1, the 2nd from 2N - 2, etc.
    # So the kth came from position 2N - k.
    n′ = 2N - k

    # Recurse until we find the "true" source of the character
    return char_at(pb, n′)
end

function part2(data::PasswordBuilder)
    data.span.start += 100_000_000_000_000
    return join(char_at(data, p) for p in data.span)
end


### Main ###

function main()
    data = parse_input("data08.txt")

    # Part 1
    part1_solution = part1(data)
    @assert part1_solution == "nhkbmvwmdwkbmdnh"
    println("Part 1: $part1_solution")

    # Part 2
    part2_solution = part2(data)
    @assert part2_solution == "bdmvwnhkkwdnhkbm"
    println("Part 2: $part2_solution")
end

main()
