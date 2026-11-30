# Description: what was the problem; how did I solve it; and (optionally)
# any thoughts on the problem or how I did.

# ]add https://github.com/jakewilliami/AdventOfCode.jl Statistics LinearAlgebra Combinatorics DataStructures StatsBase IntervalSets OrderedCollections MultidimensionalTools  # TODO: IterTools, ProgressMeter, BenchmarkTools, Memoization
using AdventOfCode.Parsing, AdventOfCode.Multidimensional
using Memoization
using ProgressMeter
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

const Index = CartesianIndex{2}

function parse_input(input_file::String)
    # M = readlines_into_char_matrix(input_file)
    # S = strip(read(input_file, String))
    L = strip.(readlines(input_file))
    return Index[Index(parse.(Int, split(line, ','))...) for line in L]
    return
    # L = get_integers.(L)
    return L
end


### Part 1 ###

function size_of_rect(i, j)
    return prod((abs(i - j) + CartesianIndex(1, 1)).I)
    error("todo")
end

function has_others_inside(A, i, j)
    error("todo")
end

function find_largest_rect(A)
    best = (nothing, nothing, 0)
    for i in 1:length(A)
        for j in i+1:length(A)
            a, b = A[i], A[j]
            # if has_others_inside(A, a, b)
            #     continue
            # end
            sz = size_of_rect(a, b)
            prev_a, prev_b, prev_sz = best
            if sz > prev_sz
                best = (a, b, sz)
            end
        end
    end
    return best
end

function part1(data)
    a, b, sz = find_largest_rect(data)
    sz
end


### Part 2 ###

function is_horizontal(i, j)
    _, c1 = i.I
    _, c2 = j.I
    # col is same then it's horiz
    return c1 == c2
end

function is_vertical(i, j)
    r1, _ = i.I
    r2, _ = j.I
    # row is same then it's vertical
    return r1 == r2
end

function along_same_line(i, j)
    is_horizontal(i, j) || is_vertical(i, j)
end

# adapted from:
#   https://github.com/jakewilliami/advent-of-code/blob/bfa2e909/2022/day18/day18.jl
function is_external(
    i::CartesianIndex{N},
    points::Vector{CartesianIndex{N}},
    in_points::Set{CartesianIndex{N}} = Set{CartesianIndex{N}}(),
    out_points::Set{CartesianIndex{N}} = Set{CartesianIndex{N}}();
    p::Bool = false,
) where {N}
    # println(points)

    # If the result has been memoised, return immediately
    i ∈ in_points && return false
    i ∈ out_points && return true

    # Otherwise, we need to start looking at each adjacent point
    seen_points = Set{CartesianIndex{N}}()
    Q = Queue{CartesianIndex{N}}()
    enqueue!(Q, i)
    p && println("("*join((i+INDEX_LEFT).I, ",")*")")
    p && println("==========================================")

    m = 1

    while !isempty(Q)
        # println(length())
        # println(length(seen_points),", ", length(points), ", ", length(Q))
        j = dequeue!(Q)
        p && println("("*join(j.I, ",")*")")
        p && println("    ", all(q ∉ points for q in Q))
        p && println("    points: ", "[",join(("("*join(x.I, ",")*")" for x in points), ","),"]")
        p && println("    queued: ", "[",join(("("*join(x.I,",")*")" for x in Q),","),"]")

        # Skip this index if it is part of the structure, or if we have already processed it
        j ∈ points && continue
        j ∈ seen_points && continue
        m += 1

        iszero(m % 10_000) && println(length(seen_points),", ", length(points), ", ", length(Q))

        push!(seen_points, j)

        # If we have seen sufficiently many points, we can safely say that they are not part
        # of the structure, so must be external
        if length(seen_points) > length(points)
            for p in seen_points
                push!(out_points, p)
            end
            return true
        end

        for d in cardinal_directions(N)
            k = j + d
            if k ∉ points && k ∉ Q
                enqueue!(Q, k)
            end
        end
    end

    for p in seen_points
        push!(in_points, p)
    end
    return false
end

function get_edges(red)
    green = Set{Index}()

    # first find the borders
    for i in 1:length(red)
        for j in i+1:length(red)
            a, b = red[i], red[j]
            along_same_line(a, b) || continue
            for k in a:b
                push!(green, k)
            end
            for k in b:a
                push!(green, k)
            end
        end
    end

    return green
end

function get_green(red)
    green = get_edges(red)

    # return green  # TODO: flood fill properly

    # then flood fill
    border = red ∪ green
    Q = Queue{Index}()
    push!(Q, rand(border))

    # t = false
    # while !t

    # end

    in_points, out_points = Set{Index}(), Set{Index}()
    while isempty(in_points)
        println(length(Q))
        i = popfirst!(Q)  # TODO: sometimes dequeue is empty here, but not often.  must be some edge case with rand(border)
        for d in cardinal_directions(2)
            j = i + d
            is_external(j, border, in_points, out_points)
        end
    end
    return in_points ∪ green
    while !isempty(Q)
        println(length(Q))
        i = popfirst!(Q)
        for d in cardinal_directions(2)
            j = i + d
            # j ∈ border && continue
            if !is_external(j, border, in_points, out_points)
                # println(in_points)
                !isempty(in_points) && return in_points ∪ green
                # return in_points
                push!(Q, j)
            end
        end
    end

    green
end

function all_in_rect(i, j)
    r1, c1 = i.I
    r2, c2 = j.I

    indices = []
    for x in CartesianIndices((min(r1,r2):max(r1,r2), min(c1,c2):max(c1,c2)))
        push!(indices, x)
    end
    return indices


    x1 = CartesianIndex(2, 5)
    x2 = CartesianIndex(7, 3)

    lo = CartesianIndex(min.(Tuple(x1), Tuple(x2))...)
    hi = CartesianIndex(max.(Tuple(x1), Tuple(x2))...)

    indices = []
    for x in CartesianIndices((lo, hi))
        push!(indices, x)
    end
    return indices


    r1, c1 = i.I
    r2, c2 = j.I

    # x, y = Index(r1, c2), Index(r2, c1)

    # create a matrix and find the offset from top left corner
    sz = abs(i - j)
    M = Matrix{Int8}(undef, sz.I...)

    top_left = Index(min(r1, r1), min(c1, c2))

    indices = []
    for i in CartesianIndices(M)
        push!(indices, i + top_left)
    end

    return indices
end

function are_all_inside_rect_coloured💀(i, j, coloured💀)
    all(k ∈ coloured💀 for k in all_in_rect(i, j))
end

function find_top_left(all_inds)
    best = (typemax(Int), typemax(Int))
    for i in all_inds
        r, c = i.I
        prev_r, prev_c = best
        if r <= prev_r && c <= prev_c
            best = (r, c)
        end
    end
    return Index(best...)
end

function find_bottom_right(all_inds)
    best = (0, 0)
    for i in all_inds
        r, c = i.I
        prev_r, prev_c = best
        if r >= prev_r && c >= prev_c
            best = (r, c)
        end
    end
    return Index(best...)
end

function render(red, green, also = (nothing, nothing))
    all_inds = red #∪ green
    # i, j = extrema_indices([i.I for i in all_inds])
    # i, j = Index(i), Index(j)
    i, j = find_top_left(all_inds), find_bottom_right(all_inds)
    r1, c1 = i.I
    r2, c2 = j.I
    r, c = max(r1, r2), max(c1, c2)
    # println(i, j)
    # i, j = Tuple(extrema(reduce(vcat, permutedims(collect(i)) for i in all_inds...), dims = 1))
    # sz = abs(i - j) #+ CartesianIndex(1, 1)
    # println(sz)
    # M = fill('.', sz.I...)
    M = fill('.', r + 4, c + 4)
    off = Index(2, 2)
    v = Index(6, 4)
    # v += INDEX_LEFT
    # M[v + off] = 'k'
    v = Index(6, 8)
    v = Index(11, 1)
    # println(M)
    for x in red
        M[x + off] = '#'
    end
    for x in green
        if x ∉ red
            M[x + off] = 'X'
        end
    end

    k, l = also
    if !isnothing(k) && !isnothing(l)
        xs = all_in_rect(k, l)
        # println(xs)
        for x in xs
            M[x + off] = '~'
        end
    end

    # for v in vetices_of_rect((CartesianIndex(11, 7), CartesianIndex(2, 3))...)
        # M[v + off] = 'k'
    # end
    # v = CartesianIndex(11, 3)
    # v = CartesianIndex(2, 7)
    v = CartesianIndex(7, 7)
    M[v + off] = 'k'


    M = transpose(M)  # i guess r,c != x,y, so need to transpose
    s = join((join(r) for r in eachrow(M)), '\n')
    println(s)
    return
end

function find_largest_rect_p2(red, green)
    coloured💀 = red ∪ green
    best = (nothing, nothing, 0)
    for i in 1:length(coloured💀)
        for j in i+1:length(coloured💀)
            a, b = coloured💀[i], coloured💀[j]

            x, y = Index(9,5), Index(2,3)
            if a == x && b == y || a == y && b == x
                println(are_all_inside_rect_coloured💀(a, b, coloured💀))
            end

            are_all_inside_rect_coloured💀(a, b, coloured💀) || continue

            sz = size_of_rect(a, b)
            # println("$a, $b, $sz")
            prev_a, prev_b, prev_sz = best
            if sz > prev_sz
                best = (a, b, sz)
            end
        end
    end
    return best
end

function find_largest_rect_p2(red, green)
    coloured💀 = red ∪ green
    best = (nothing, nothing, 0)
    for i in 1:length(red)
        for j in i+1:length(red)
            a, b = red[i], red[j]

            # x, y = Index(9,5), Index(2,3)
            # if a == x && b == y || a == y && b == x
                # println(are_all_inside_rect_coloured💀(a, b, coloured💀))
            # end

            are_all_inside_rect_coloured💀(a, b, coloured💀) || continue

            sz = size_of_rect(a, b)
            # println("$a, $b, $sz")
            prev_a, prev_b, prev_sz = best
            if sz > prev_sz
                best = (a, b, sz)
            end
        end
    end
    return best
end

# I realised that if the corner (i) has more than 2
# function is_index_concave(i, edges)
#     sum(cardinal_directions(2)) do d
#         j = i + d
#         j ∈ edges
#     end > 2
# end
#
# function is_index_convex(i, edges)
#     d = sum(cardinal_directions(2)) do d
#         j = i + d
#         j ∈ edges
#     end
# end

# function flood_fill(i)
#     Q = Queue{Index}()
#     push!(Q, i)
#     while !isempty(Q)
#         j = popfirst!(Q)
#
#     end
# end

# Ray casting:
# Shoot a horizontal ray to the right from the point and count how many times it crosses polygon edges. If crossings are odd → inside; even → outside.
# https://github.com/jakewilliami/advent-of-code/blob/bfa2e909/2023/day10/day10.jl
@memoize function point_on_segment(p, i, j, ε = 1e-12)
    # Check collinearity (cross product ~ 0) and within bounding box
    d1, d2 = p - i, j - i
    (dx1, dy1), (dx2, dy2) = d1.I, d2.I
    cross = dx1 * dy2 - dy1 * dx2
    abs(cross) > ε && return false
    ix, iy = i.I
    jx, jy = j.I
    px, py = p.I
    dot = dx1 * (px - jx) + dy1 * (py - jy)
    # point between x1,y1 and x2,y2
    return dot <= ε
end

@memoize function point_in_polygon_even_odd(p, edges)
    px, py = p.I
    n = length(edges)
    inside = false
    for (idx, i) in enumerate(edges)
        # println(idx)
        j = edges[mod1(idx+1,n)]
        ix, iy = i.I
        jx, jy = j.I

        # check if point is on the segment
        if point_on_segment(p, i, j)
            return "on_edge"
        end

        # ray casting test: check if edge crosses horizontal ray to the right of point
        # we consider edges where iy <= py < jy or jy <= py < iy
        if ((iy > py) != (jy > py))  # true if py is between iy and jy
            # compute i coordinate of intersection of edge with horiz line y = py
            x_int = ix + (py - iy) * (jx - ix) / (jy - iy)
            if x_int > px
                inside = !inside
            end
        end
    end
    return inside ? "inside" : "outside"
end

function all_inside(i, j, edges)
    all(point_in_polygon_even_odd(p, edges) != "outside" for p in all_in_rect(i, j))
end

function find_largest_rect_p2(red)
    edges = sort(collect(get_edges(red)))
    # coloured💀 = red ∪ green
    best = (nothing, nothing, 0)
    # N = length(combinations(red))
    # p =

    for i in 1:length(red)
        println("$i/$(length(red))")
        for j in i+1:length(red)
            println("    $j/$(length(red)-i+1)")
            a, b = red[i], red[j]

            println("        before ($a, $b)")
            all_inside(a,b, edges) || continue
            println("        after")

            sz = size_of_rect(a, b)
            # println("$a, $b, $sz")
            prev_a, prev_b, prev_sz = best
            if sz > prev_sz
                best = (a, b, sz)
            end
        end
    end
    return best
end

function passing_vert_border(p, edges)
    up, down = p + INDEX_UP, p + INDEX_DOWN
    return all(x ∈ edges for x in (p, up, down))
end

# TODO: needs to count if it's passing a VERTICAL line, not just any line
function count_number_border_intersects_to_left(p, edges)
    x, y = p.I  # TODO: not right
    inside = false
    while last(p.I) > 0
        # println(p)
        # if p ∈ edges
        if passing_vert_border(p, edges)
            inside = !inside
        end
        p += INDEX_LEFT
        # TODO: parity solution
    end
    return inside
end

function is_corner(i, edges)
    sum(cardinal_directions(2)) do d
        j = i + d
        j ∈ edges
    end >= 2
end

@memoize function point_in_shape(p, edges)
    count_number_border_intersects_to_left(p, edges)
end

# Can't we just check that each row boundary is in the shape?  Does that mean that every point inside that will be in the shape?  Not necessarily...
function all_row_bounds(i, j)
    r1, c1 = i.I
    r2, c2 = j.I

    indices = []
    for x in CartesianIndices((min(r1,r2):max(r1,r2), min(c1,c2):max(c1,c2)))
        push!(indices, x)
    end
    return indices
end

function vetices_of_rect(i, j)
    r1, c1 = i.I
    r2, c2 = j.I

    return [
        Index(min(r1,r2),min(c1,c2)), Index(max(r1,r2),max(c1,c2)),
        Index(min(r1,r2),max(c1,c2)), Index(max(r1,r2),min(c1,c2)),
    ]
    return [i, j, Index(min(r1,r2),max(c1,c2)), Index(max(r1,r2),min(c1,c2))]

    indices = []
    for x in CartesianIndices((min(r1,r2):max(r1,r2), min(c1,c2):max(c1,c2)))
        push!(indices, x)
    end
    return indices
end

@memoize function all_inside(i, j, edges)
    # p ∈ edges is important here as point_in_shape doesn't account for edges
    # OLD:
    # all(p ∈ edges || point_in_shape(p, edges) for p in all_in_rect(i, j))
    # TODO: even with this optimisation of just using vertices, it takes so long
    all(p ∈ edges || point_in_shape(p, edges) for p in vetices_of_rect(i, j))
    # all(p ∈ edges || is_corner(p, edges) for p in vetices_of_rect(i, j))
end

function find_largest_rect_p2(red)
    println(red)
    edges = sort(collect(get_edges(red)))
    # coloured💀 = red ∪ green
    best = (nothing, nothing, 0)
    # N = length(combinations(red))
    # p =

    for i in 1:length(red)
        println("$i/$(length(red))")
        for j in i+1:length(red)
            println("    $j/$(length(red)-i+1)")
            a, b = red[i], red[j]
            if a == Index(11, 1) || b == Index(11, 1)
                println("!!!!!!! $a $b")
            end

            println("        before ($a, $b)")
            all_inside(a, b, edges) || continue
            println("        after")

            sz = size_of_rect(a, b)
            # println("$a, $b, $sz")
            prev_a, prev_b, prev_sz = best
            if sz > prev_sz
                best = (a, b, sz)
            end
        end
    end
    return best
end

# TODO: can we go row by row?  check end of each row
# TODO: does your polygon change if you add a rectangle?

# function get_polygon_edges(points)
# end

function part2(data)
    red = data
    green = get_green(red)
    # println(green)
    # all_in_bounds = red ∪ green
    # render(red, green, (CartesianIndex(2, 5), CartesianIndex(11, 2)))
    # println(CartesianIndex(2, 7))
    # println()
    t = (CartesianIndex(7, 1), CartesianIndex(11, 7))
    println(vetices_of_rect(t...))
    println()
    render(red, green)
    println()
    render(red, green, t)
    # render(red, green, (CartesianIndex(2, 5), CartesianIndex(7, 3)))
    # println("here")
    # find_largest_rect_p2(red, green)

    # TODO: instead of finding all green first, can't we just go through the rectangle options and flood fill from there?  would that work?

    # println()
    # println(is_external(Index(6, 4), all_in_bounds, p = true))
    # println(is_external(Index(6, 8), all_in_bounds))

    edges = sort(collect(get_edges(red)))
    # println(point_in_polygon_even_odd(Index(6, 4), edges))
    # println(point_in_polygon_even_odd(Index(6, 8), edges))
    println(point_in_shape(Index(6, 4), edges))
    println(point_in_shape(Index(6, 8), edges))
    println(point_in_shape(Index(2, 7), edges))
    println(point_in_shape(Index(7, 7), edges))

    find_largest_rect_p2(red)

    # part1(all_in_bounds)
    # find_largest_rect_p2(red, green)
end


### Main ###

function main()
    data = parse_input("data09.txt")
    data = parse_input("data09.test.txt")
    # println(data)

    # Part 1
    part1_solution = part1(data)
    # @assert part1_solution == 4750092396
    println("Part 1: $part1_solution")

    # Part 2
    part2_solution = part2(data)
    # @assert part2_solution ==
    println("Part 2: $part2_solution")
end

main()
