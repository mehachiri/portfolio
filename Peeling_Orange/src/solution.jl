using JSON3
using Graphs

# ---------------------------------------------------------------------------
# Network container: graph topology + arc attributes (ω, c)
# ---------------------------------------------------------------------------
struct Network
    graph::SimpleDiGraph{Int}
    json_to_vertex::Dict{Int,Int}          # JSON node id -> Julia vertex
    vertex_to_json::Dict{Int,Int}          # inverse
    metric::Dict{Tuple{Int,Int},Float64}   # (u,v) -> ω(a)
    capacity::Dict{Tuple{Int,Int},Float64} # (u,v) -> c(a)
    id_to_arc::Dict{Int,Tuple{Int,Int}}    # link id -> (u,v)
end

function load_network(path::AbstractString)
    data = JSON3.read(read(path, String))
    n = length(data.nodes)

    json_to_vertex = Dict(Int(node.id) => v for (v, node) in enumerate(data.nodes))
    vertex_to_json = Dict(v => k for (k, v) in json_to_vertex)

    g = SimpleDiGraph(n)
    metric   = Dict{Tuple{Int,Int},Float64}()
    capacity = Dict{Tuple{Int,Int},Float64}()
    id_to_arc = Dict{Int,Tuple{Int,Int}}()

    for link in data.links
        u = json_to_vertex[Int(link.from)]
        v = json_to_vertex[Int(link.to)]
        add_edge!(g, u, v)
        metric[(u, v)]   = Float64(link.metric)
        capacity[(u, v)] = Float64(link.capacity)
        id_to_arc[Int(link.id)] = (u, v)
    end

    return Network(g, json_to_vertex, vertex_to_json, metric, capacity, id_to_arc)
end

# ---------------------------------------------------------------------------
# Traffic matrix: demands D and volumes ν(d,t)
# ---------------------------------------------------------------------------
function load_traffic_matrix(path::AbstractString, net::Network)
    data = JSON3.read(read(path, String))
    demands = [
        (id = i - 1,
         s = net.json_to_vertex[Int(d.s)],
         t = net.json_to_vertex[Int(d.t)],
         v = Float64.(d.v))
        for (i, d) in enumerate(data.demands)
    ]
    return (num_time_slots = Int(data.num_time_slots), demands = demands)
end

# ---------------------------------------------------------------------------
# Intervention scenario: κ(t) and q(t)
# ---------------------------------------------------------------------------
function load_scenario(path::AbstractString)
    data = JSON3.read(read(path, String))
    budget = Dict(Int(b.t) => Int(b.value) for b in data.budget)
    interventions = Dict(Int(iv.t) => Int.(iv.links) for iv in data.interventions)
    return (max_segments = Int(data.max_segments), budget = budget, interventions = interventions)
end

# ---------------------------------------------------------------------------
# Weight matrix for Dijkstra, restricted to arcs still available at time t
# (down_links = arc ids removed by q(t); pass Int[] for the nominal state)
# ---------------------------------------------------------------------------
function weight_matrix(net::Network, down_links::Vector{Int} = Int[])
    n = nv(net.graph)
    down_arcs = Set(net.id_to_arc[id] for id in down_links)

    W = fill(Inf, n, n)
    for v in 1:n
        W[v, v] = 0.0
    end
    for (u, v) in keys(net.metric)
        (u, v) in down_arcs && continue
        W[u, v] = net.metric[(u, v)]
    end
    return W
end

# ---------------------------------------------------------------------------
# Forwarding graph FG(s,t): all arcs lying on SOME shortest path from s to t
# Returns the set of arcs and the shortest-path distance.
# ---------------------------------------------------------------------------
function forwarding_graph(net::Network, s::Int, t::Int, W::Matrix{Float64})
    # dist_from_s[v] = shortest distance s -> v
    ds = dijkstra_shortest_paths(net.graph, s, W).dists

    # dist_to_t[v] = shortest distance v -> t  (Dijkstra on the reverse graph)
    rg = reverse(net.graph)
    Wt = permutedims(W)  # weight of (v,u) in rg == weight of (u,v) in g
    dt = dijkstra_shortest_paths(rg, t, Wt).dists

    dist_st = ds[t]
    arcs = Tuple{Int,Int}[]
    if isfinite(dist_st)
        for (u, v) in keys(net.metric)
            haskey(net.metric, (u, v)) || continue
            w = W[u, v]
            isfinite(w) || continue
            # (u,v) is on some shortest path s->t iff
            # dist(s,u) + w(u,v) + dist(v,t) == dist(s,t)
            if isfinite(ds[u]) && isfinite(dt[v]) && ds[u] + w + dt[v] == dist_st
                push!(arcs, (u, v))
            end
        end
    end
    return (distance = dist_st, arcs = arcs)
end

# ---------------------------------------------------------------------------
# Smoke test
# ---------------------------------------------------------------------------
if abspath(PROGRAM_FILE) == @__FILE__
    net = load_network("C:\\Users\\omar\\projects\\orange ferrand\\summer-school-ISIMA-OTH\\project\\setA\\setA-01-net.json")
    tm  = load_traffic_matrix("C:\\Users\\omar\\projects\\orange ferrand\\summer-school-ISIMA-OTH\\project\\setA\\toy-tm.json", net)
    sc  = load_scenario("C:\\Users\\omar\\projects\\orange ferrand\\summer-school-ISIMA-OTH\\project\\setA\\toy-scenario.json")

    s = net.json_to_vertex[0]  # v0
    t = net.json_to_vertex[5]  # v5

    W = weight_matrix(net)               # nominal state, t=0
    fg = forwarding_graph(net, s, t, W)

    println("distance(v0,v5) = ", fg.distance)   # expect 200 (0->1->3->5 or 0->1->4->6->5/0->1->4->3->5)
    println("arcs in FG(v0,v5): ")
    for (u, v) in fg.arcs
        println("  ", net.vertex_to_json[u], " -> ", net.vertex_to_json[v])
    end
end