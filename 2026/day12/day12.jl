# For the final problem of the month, we are given only one problem to solve.  We have
# a schematic of a workshop, consisting of rooms that have a base (mundane) layout,
# but can also themselves contain othe rrooms (recursive).  Each room can be deployed
# in recursive mode (as a grid of other rooms), or mundane mode (as a grid of walls and
# empty spaces).
#
# In the mundane layout of the room, there is a single empty space on each wall of the
# grid, representing the doorway on that side of the room.
#
# In the problem, we are asked to find the shortest path from the left side of the
# workshop to the right, after eight recursive expansions.  Naturally, I wanted to expand
# these out and do simple path-finding, but the resulting map is far too large to load
# into memory.
#
# However, I realised that we don't need to keep any real information about the mundane
# layout; we only need to keep track of the doors' positions for each room, and how
# many steps it takes to reach another door.  Once you frame the problem like this,
# tiling the rooms together becomes quite simple.
#
# For individual rooms, we can compute the distances between doorways trivially using BFS,
# because every step has equal cost.
#
# We can then condense down our representation of a room into four nodes of a weighted
# graph; the nodes represent the direction of the door in the room, and the weight
# represents the distance to the next node.  To cojoin rooms together, we just need to
# match their corresponding doors' directions (at one additional step per connection to
# get between rooms).
#
# Then, using Dijkstra's, we can compute the shortest distances between the doorways of
# this larger room.  Conveniently, any non-central boundary doorways appear to lead to
# dead ends (we have verified this in the graph), so we only need to retain the four
# central doorways and distances between them.
#
# Once we have reduced this larger room into another small table of doorway distances, we
# can repeat the process to construct progressively larger rooms.  The distances between
# paths grow very large, but the size of the graph does not.
#
# So rather than constructing the entire workshop and finding a path through it, we can
# repeatedly summarise the internal structure of the rooms, using only the distances
# between their entrances and exits.  Fun problem!


using AdventOfCode.Types, AdventOfCode.Parsing, AdventOfCode.Multidimensional
using DataStructures
using Graphs
using SimpleWeightedGraphs


### Doorways and Indices ###

const Index = CartesianIndex{2}

# Return the central index along the boundary of matrix A in cardinal direction d.
#
# The boundary must have an odd number length for there to be a middle index.
function middle_boundary_index(A::Matrix{T}, d::Direction{2}) where {T}
    I = boundary_indices(A, d)
    @assert isodd(length(I))
    return I[cld(length(I), 2)]
end

# Locate the unique doorway (the only empty cell) along each wall of a room.
function doorways(M::Matrix{Char})
    # We must have been given the mundane map
    @assert all(c -> c ∈ ('.', '#'), M)

    D = Dict{Direction{2}, Index}()

    for d in cardinal_directions(2)
        D[d] = only(
            i for i in boundary_indices(M, d) if M[i] == '.'
        )

        # In our input, every doorway is centred along its wall.  This ensures that
        # doorways align when the rooms are tiled together.  A convenient property
        # of the puzzle input.
        @assert D[d] == middle_boundary_index(M, d)
    end

    return D
end


### Distances ###

# Compute the shortest path (using BFS) from start to every reachable empty cell in
# the matrix M.
#
# Assumes the input matrix is a mundane grid (i.e., where '.' represents an empty cell).
function distances_from(M::Matrix{Char}, start::Index)
    D, Q = Dict{Index, Int}(start => 0), Queue{Index}()
    enqueue!(Q, start)

    while !isempty(Q)
        i = dequeue!(Q)

        for d in cardinal_directions(2)
            j = i + d

            # Ensure it is a valid path index and we haven't already seen it
            hasindex(M, j) || continue
            M[j] == '.' || continue
            haskey(D, j) && continue

            # Store the distance and enqueue the next index for exploration
            D[j] = D[i] + 1
            enqueue!(Q, j)
        end
    end

    return D
end

const DoorPair = UnorderedPair{Direction{2}}
const DoorDistances = Dict{DoorPair, Int}

# Compress/summarise a room into information about the distance between its doorways.
# The result is effectively a weighted graph, whose nodes/vertices are the doorways and
# whose weights are the distance between two doorways.
#
# Every room in a mundane matrix has only four doorways, one on each wall.  It doesn't
# matter how we get through the room; it only matters the distance between each doorway.
# These distances are also symmetric (any path can be traversed in reverse at the same
# cost), so we use unordered pairs of doorways as the keys to the output dictionary.
# If two doorways cannot reach one another, they are not in the output dictionary.
function door_distances(M::Matrix{Char})
    doors, R = doorways(M), DoorDistances()

    for (d₁, i) in doors
        D = distances_from(M, i)

        for (d₂, j) in doors
            p = DoorPair(d₁, d₂)
            haskey(D, j) && (R[p] = D[j])
        end
    end

    return R
end


### Parse Input ###

struct Room
    name::Char
    recursive::Matrix{Char}
    mundane::Matrix{Char}
    distances::DoorDistances
end

Room(name::Char, recursive::Matrix{Char}, mundane::Matrix{Char}) =
    Room(name, recursive, mundane, door_distances(mundane))

const Rooms = Dict{Char, Room}

const ROOM_HEADER_PAT = r"^Room \"(\w)\":$"

# Finally, now that we have a convenient graphical representation of the rooms, we can
# parse the input and store all of that information inside.  We also do some additional
# validations in the parsing to ensure some properties about the input hold.
function parse_input(input_file::String)
    S = readchomp(input_file)
    P = split(S, "\n\n", keepempty = false)
    R = Rooms()

    # Needs to be split into chunks of 3
    @assert iszero(length(P) % 3)

    for (header, recursive, mundane) in Iterators.partition(P, 3)
        m = match(ROOM_HEADER_PAT, strip(header))
        @assert !isnothing(m)

        name = only(only(m.captures))
        A1 = Parsing._lines_into_matrix(split(recursive, '\n'))
        A2 = Parsing._lines_into_matrix(split(mundane, '\n'))

        R[name] = Room(name, A1, A2)
    end

    # Every room referenced by a recursive template must be defined
    @assert all(haskey(R, c) for r in values(R) for c in r.recursive)

    # All rooms must have compatible dimensions for their doorways to align
    @assert allequal(size(r.mundane) for r in values(R))
    @assert allequal(size(r.recursive) for r in values(R))

    return R
end


### Graph Solver ###

# Construct a weighted graph representing a template of smaller rooms.
#
# Each vertex reptresents a particular doorway of a particular room.  There are two
# types of edges:
#   1. Internal edges, weighted by the distance between two doorways; and
#   2. External edges, connecting adjacent rooms at the cost of one additional step.
function construct_graph(template::Matrix{Char}, summaries::Dict{Char, DoorDistances})
    # Assign a unique vertex ID to each doorway of each room, identified by the room's
    # position in the template and the direction of its doorway.
    ids = Dict{Tuple{Index, Direction{2}}, Int}()

    for i in CartesianIndices(template), d in cardinal_directions(2)
        ids[(i, d)] = length(ids) + 1
    end

    # Distances are symmetric and represent integer numbers of steps
    G = SimpleWeightedGraph{Int, Int}(length(ids))

    for i in CartesianIndices(template)
        # Connect doorways within the same room using its distance summary
        for ((d₁, d₂), w) in summaries[template[i]]
            d₁ == d₂ && continue
            u, v = ids[(i, d₁)], ids[(i, d₂)]
            add_edge!(G, u, v, w)
        end

        # Connect doorways between neighbouring rooms
        for d in cardinal_directions(2)
            j = i + d
            hasindex(template, j) || continue

            # Leaving a room in direction d means entering its neighbour through the
            # doorway in the opposite direction (rot180(d))
            u, v = ids[(i, d)], ids[(j, rot180(d))]

            # Each pair of neighbours is encountered twice, but the graph is undirected,
            # so we only need to add the edge once.
            u < v || continue

            add_edge!(G, u, v, 1)
        end
    end

    return G, ids
end

# To check our observation about our input grids, we should verify that we can discard
# all but the four central boundary doorways.  Any other boundary doorway must lead to
# a dead end.  This appears to be a convenient property of the input, but we should check.
function validate_boundary_reduction(
    G::SimpleWeightedGraph,
    ids::Dict{Tuple{Index, Direction{2}}, Int},
    template::Matrix{Char},
    doors::Dict{Direction{2}, Int},
)
    # The vertex IDs of every doorway along the outer boundary
    boundary = Set(
        ids[(i, d)]
        for d in cardinal_directions(2)
        for i in boundary_indices(template, d)
    )

    # The four central doorways that we intend to retain
    retained = Set(values(doors))

    # A connected component is a collection of mutually reachable vertices
    for C in connected_components(G)
        exits = intersect(boundary, C)

        # If a component contains at most one boundary doorway, it cannot provide a path
        # between distinct boundary doorways
        length(exits) <= 1 && continue

        # Otherwise, all its boundary doorways must be retained to avoid losing potentially
        # useful paths
        @assert exits ⊆ retained
    end

    return nothing
end

# Compose a template of smaller rooms into a single larger room, and summarise it by
# the shortest distances between its four central doorways.
#
# In the input, summaries[c] contains the doorway distances for room type c at the previous
# level of expansion.
function compose_rooms(template::Matrix{Char}, summaries::Dict{Char, DoorDistances})
    G, ids = construct_graph(template, summaries)

    # The doorway of the larger room is the outward-facing doorway of the middle room,
    # along each of its four boundaries
    doors = Dict{Direction{2}, Int}(
        d => ids[(middle_boundary_index(template, d), d)]
        for d in cardinal_directions(2)
    )

    # Ensure that discarding the noncentral doorways will not lose any paths between
    # distinct boundary doorways
    validate_boundary_reduction(G, ids, template, doors)

    # Now we can compute the shortest paths between the retained doorways, producing a
    # new distance summary for this room.
    R = DoorDistances()
    for (d₁, u) in doors
        D = dijkstra_shortest_paths(G, u).dists

        for (d₂, v) in doors
            D[v] == typemax(Int) && continue
            R[DoorPair(d₁, d₂)] = D[v]
        end
    end

    return R
end

# Starting with the distance summaries of all mundane rooms, we repeatedly compose them
# into summaries of progressively larger recursive rooms until we reach the required
# depth of expansion.  We can then obtain the shortest distance between the left and
# right doorways of the resulting workshop.
function fewest_steps(data::Rooms, expansions::Int)
    summaries = Dict{Char, DoorDistances}(c => r.distances for (c, r) in data)

    # The initial recursive deployment of the room requires one composition, in addition
    # to the specified number of recursive expansions.
    for _ in 0:expansions
        # Construct all summaries at the next level using summaries from the previous level
        summaries = Dict{Char, DoorDistances}(
            c => compose_rooms(r.recursive, summaries)
            for (c, r) in data
        )
    end

    # The workshop is now an expanded instance of room T.  The shortest path across the
    # workshop is the distance between its left and right doorways.
    return summaries['T'][DoorPair(INDEX_LEFT, INDEX_RIGHT)]
end


### Main ###

function main()
    data = parse_input("data12.txt")

    solution = fewest_steps(data, 8)
    @assert solution == 999931864271214
    println("Part 1: $solution")
end

main()
