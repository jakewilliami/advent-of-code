# We are given a list of connections between IDs indicating connections to each other:
#   x-y
#
# So this would indicate that there is a connection between x and y.  Sometimes you
# might see:
#   x-y,z,w
#
# Which would imply connections between x and y, x and z, and x and w.
#
# We are effectively told that there is a way to neatly map these connections in a
# square grid.  To parse the input, we make an adjacency map.  We also set type
# aliases to help us understand what different data represent.

# In part 1, we are asked to find the ID of the node at the centre of the grid.
#
# My initial implementation (after some consideration) was to do BFS starting at the
# corners (of which there are exactly 4, and we know which ones they are because they
# only have two connections), and walk the grid until we're finished.  The last element
# is the centre of the grid (as it takes longest to get to).
#
# After doing some more work on the solution, a better (and more obvious) solution
# appeared.  We can use BFS to measure the distance between any two node (i.e., the
# number of hops it takes to get from one to another).  We can then simply find the
# node in the graph that is equidistant from all corners; that should be the middle one.
#
# Note that it was cheaper to compute all the distances at the same time, as we have to
# do BFS anyway so might as well store them in one pass.
#
# For part 2, we were given three known coordinates, and were asked to find the Cartesian
# coordinate of the node whose ID is 2026.  Initially, I started building out the full
# grid and mapping every node to an index, and rotating or otherwise transforming the
# grid to match up with the known values.  However, there was a slightly better solution.
#
# From the known positions, we can find some more information out about our grid;
# specifically, we can find out what the corners' positions are (e.g., if this corner
# is at position x, y, would this be consistent with our information about the known
# positions?).  Once we have the corners, we can do the same for the target (2026):
# do the candidate coordinates for 2026 (some x, y) align with the proposed coordinates
# for a corner from the previous step?  If we find this position, it's a possible location
# for the 2026 node that is consistent with all the given information.  We assume that
# all this information uniquely determines the coordinates of the target.

using DataStructures


### Parse Input ###

const ID = Int
const Distances = Dict{ID, Int}
const Index = CartesianIndex{2}
const PosMap = Dict{ID, Index}

# Effectively an adjacency map; for any ID, what is it adjacent to
const ConnMap = DefaultDict{ID, Set{ID}}
ConnMap() = ConnMap(() -> Set{ID}())

function parse_input(input_file::String)
    D = ConnMap()

    for line in eachline(input_file)
        line = strip(line)

        # Format: x-y[,z,w,...]
        A = split(line, '-')
        @assert length(A) == 2

        a = parse(Int, A[1])
        B = parse.(Int, split(A[2], ','))

        # Add to adjacency map
        for b in B
            push!(D[a], b)
            push!(D[b], a)
        end
    end

    return D
end


### Part 1 ###

# Calculate distances from start node to every other node using BFS
function distances_from(C::ConnMap, start::ID)
    D, Q = Distances(start => 0), Queue{ID}()
    enqueue!(Q, start)

    while !isempty(Q)
        k = dequeue!(Q)

        for k′ in C[k]
            if !haskey(D, k′)
                D[k′] = D[k] + 1
                enqueue!(Q, k′)
            end
        end
    end

    return D
end

function part1(data::ConnMap)
    # Corners of the grid necessarily only have two connecting nodes
    corners = ID[k for (k, v) in data if length(v) == 2]

    # If we calculate the distance from each corner to every other ID, the then we can
    # efficiently search for the IDs that are equally as far from all corners.  That
    # should return a single point, which is the middle of the grid.
    #
    # NOTE: Because the grid is square, you could also find the points that are exactly
    # isqrt(length(data)) - 1 away from all corners.
    dists = Distances[distances_from(data, c) for c in corners]
    candidates = ID[k for k in keys(data) if allequal(d[k] for d in dists)]

    @assert length(candidates) == 1
    return only(candidates)
end


### Part 2 ###

manhattan_distance(a::Index, b::Index) = sum(abs, Tuple(a - b))

# Calculate the set of all points that is d steps (Manhattan distance) from c.
# d is therefore the radius of the ring.  (Technically if you were to map these,
# it would look more like a diamond than a ring 💍.)
#
# Any point on this ring is some number of steps left or right (dx) plus some
# number of steps up or down, and they must add to the distance:
#   <wikipedia.org/wiki/Manhattan_distance>
#
# So we go through every possible dx, and whatever the remainder from the distance
# (r) is how far we have to go up or down.  This gives us two points for each dx:
# one above and one below.
#
# NOTE: When r is 0, they are the same point (as you have no steps left to go up
# or down), but no duplicates are added as the ring is a Set.
#
# NOTE: this "ring" is not to be confused with the algebraic structure.
function ring(c::Index, d::Int)
    x, y = Tuple(c)
    A = Set{Index}()

    for dx in -d:d
        r = d - abs(dx)
        push!(A, Index(x + dx, y + r))
        push!(A, Index(x + dx, y - r))
    end

    return A
end

# Using information about the known positions, we can work out where the target is
# from its distance to each of the known positions, and thereby triangulate the
# answer.
#
# It is slightly complicated as we can't find the target from the three known nodes
# in one pass, because they don't provide enough information to find the target's
# exact position.
#
# The "ring" around each of the known ID is a diamond.  However, at the target's position,
# the edges of all three rings run along the same line.  So the ring overlaps along a
# whole edge, instead of collapsing to a single point.
#
# Corners don't have this problem,, as the grid is entirely on one side of a corner, so
# its ring (within the bounds of the grid) is a single straight edge, and for two of
# the corners, that edge cuts across the line of candidates instead of running along
# it.  It crosses at a single point, and the ring's radius defines where that is.  We
# don't know which corners those are, so we check all four.  We also don't know where
# the corners are, so we have to find them first, from the known IDs.
function triangulate_target(C::ConnMap, known::PosMap, target::ID)
    corner_ids = ID[k for (k, v) in C if length(v) == 2]
    D = Dict{ID, Distances}(c => distances_from(C, c) for c in corner_ids)

    # First, we need to find out where the corners are.  We have some known IDs, so we
    # can calculate how far each corner is from the first known ID.  The corner must be
    # somewhere on the ring around that ID at that distance.
    #
    # To disambiguate, we need to find the point on the ring that also has the right
    # distances from the other known IDs.
    #
    # NOTE: there can be more than one point that fits, but they all *seem to*  behave
    # the same for the next step (at least for my input), so we can just take one.
    #
    # NOTE: any known ID will do as the centre of the ring, as long as the distance we
    # use for the radius is the distance to that same ID.
    corners = PosMap()
    anchor = first(keys(known))

    # For each node (and associated distances), we search for every point in the ring
    # around a known position to triangulate the answer.
    for (id, d) in D
        for p in ring(known[anchor], d[anchor])
            # p is the position of a corner if its Manhattan distance to each known
            # node's position is equal to the corner's BFS distance (hops) to that ID.
            if all(manhattan_distance(p, kp) == d[kid] for (kid, kp) in known)
                corners[id] = p
                break
            end
        end
    end
    @assert length(corners) == length(corner_ids)

    # Now we can find where the target is.  This is basically the same as the previous
    # step, but now each corner acts as the known points, instead of our given known
    # points.  We know how far the target is from the first corner, so it must be on the
    # ring around that corner.
    #
    # To disambiguate, we find the point on the ring that also has the right distance
    # from every other corner (and hope there is only one!).
    c1 = first(corner_ids)
    candidates = Index[]
    for p in ring(corners[c1], D[c1][target])
        if all(manhattan_distance(p, kp) == D[kid][target] for (kid, kp) in corners)
            push!(candidates, p)
        end
    end

    @assert length(candidates) == 1
    return only(candidates)
end



function part2(data::ConnMap)
    known = PosMap(1 => Index(47, 30), 2 => Index(29, 59), 3 => Index(56, 35))
    i = triangulate_target(data, known, 2026)
    return join(Tuple(i), ',')
end


### Main ###

function main()
    data = parse_input("data06.txt")

    # Part 1
    part1_solution = part1(data)
    @assert part1_solution == 1347
    println("Part 1: $part1_solution")

    # Part 2
    part2_solution = part2(data)
    @assert part2_solution == "33,41"
    println("Part 2: $part2_solution")
end

main()
