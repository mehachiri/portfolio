# helpers.jl
using JSON3, Graphs, JuMP, HiGHS, Printf

# ===========================================================================
# STEP 1 — Load the physical network at t = 0
# ===========================================================================
struct NetworkGraph
    graph::SimpleDiGraph{Int}
    json_to_vertex::Dict{Int,Int}
    vertex_to_json::Dict{Int,Int}
    metric::Dict{Tuple{Int,Int},Float64}
    capacity::Dict{Tuple{Int,Int},Float64}
    id_to_arc::Dict{Int,Tuple{Int,Int}}
end

function load_network(path::AbstractString)
    data = JSON3.read(read(path, String))
    n = length(data.nodes)
    j2v = Dict(Int(node.id) => v for (v, node) in enumerate(data.nodes))
    v2j = Dict(v => k for (k, v) in j2v)
    g = SimpleDiGraph(n)
    metric, capacity, id2arc = Dict{Tuple{Int,Int},Float64}(), Dict{Tuple{Int,Int},Float64}(), Dict{Int,Tuple{Int,Int}}()
    for link in data.links
        u, v = j2v[Int(link.from)], j2v[Int(link.to)]
        add_edge!(g, u, v)
        metric[(u, v)]   = Float64(link.metric)
        capacity[(u, v)] = Float64(link.capacity)
        id2arc[Int(link.id)] = (u, v)
    end
    return NetworkGraph(g, j2v, v2j, metric, capacity, id2arc)
end

edge_attributes(net::NetworkGraph, u::Integer, v::Integer) =
    (metric = net.metric[(u, v)], capacity = net.capacity[(u, v)])

# ===========================================================================
# STEP 2 — Routing coefficients r(i,j,a,0)
# ===========================================================================
# Dijkstra + shortest-path counting sigma, O(n^2) per source (fine for Set A)
function dijkstra_counts(g::SimpleDiGraph, s::Int, W::Matrix{Float64})
    n = nv(g)
    dist = fill(Inf, n); dist[s] = 0.0
    sigma = zeros(Int, n); sigma[s] = 1
    visited = falses(n)
    for _ in 1:n
        u, best = 0, Inf
        for v in 1:n
            if !visited[v] && dist[v] < best
                u, best = v, dist[v]
            end
        end
        u == 0 && break
        visited[u] = true
        for v in outneighbors(g, u)
            w = W[u, v]
            isfinite(w) || continue
            alt = dist[u] + w
            if alt < dist[v] - 1e-9
                dist[v], sigma[v] = alt, sigma[u]
            elseif abs(alt - dist[v]) < 1e-9
                sigma[v] += sigma[u]
            end
        end
    end
    return dist, sigma
end

function weight_matrix(net::NetworkGraph)
    n = nv(net.graph)
    W = fill(Inf, n, n)
    for v in 1:n; W[v, v] = 0.0; end
    for (u, v) in keys(net.metric)
        W[u, v] = net.metric[(u, v)]
    end
    return W
end

# r[(i,j)][(u,v)] = value  (demand-pair indexed)
function compute_r(net::NetworkGraph)
    g, W = net.graph, weight_matrix(net)
    n = nv(g)
    ds = Vector{Vector{Float64}}(undef, n); sigs = Vector{Vector{Int}}(undef, n)
    for i in 1:n
        ds[i], sigs[i] = dijkstra_counts(g, i, W)
    end
    rg = reverse(g); Wt = permutedims(W)
    dt = Vector{Vector{Float64}}(undef, n); sigt = Vector{Vector{Int}}(undef, n)
    for j in 1:n
        dt[j], sigt[j] = dijkstra_counts(rg, j, Wt)
    end
    arcs = [(u, v) for u in 1:n for v in outneighbors(g, u)]
    r = Dict{Tuple{Int,Int},Dict{Tuple{Int,Int},Float64}}()
    for i in 1:n, j in 1:n
        i == j && continue
        dij = ds[i][j]
        isfinite(dij) || continue
        for (u, v) in arcs
            w = W[u, v]
            if isfinite(ds[i][u]) && isfinite(dt[j][v]) && abs(ds[i][u] + w + dt[j][v] - dij) < 1e-6
                val = sigs[i][u] * sigt[j][v] / sigs[i][j]
                d = get!(r, (i, j), Dict{Tuple{Int,Int},Float64}())
                d[(u, v)] = val
            end
        end
    end
    return r
end

# arc-indexed inversion: inv[(u,v)] = [(i,j,val), ...] — needed for constraint (3)
function invert_r(r)
    inv = Dict{Tuple{Int,Int},Vector{Tuple{Int,Int,Float64}}}()
    for ((i, j), arcmap) in r, ((u, v), val) in arcmap
        push!(get!(inv, (u, v), Tuple{Int,Int,Float64}[]), (i, j, val))
    end
    return inv
end

# ===========================================================================
# STEP 3 — Assemble the Data section for t = 0
# ===========================================================================
struct InstanceData
    net::NetworkGraph
    r_inv::Dict{Tuple{Int,Int},Vector{Tuple{Int,Int,Float64}}}
    demands::Vector{NamedTuple}   # (id, s, t, v0)
    max_seg::Int
end

function load_instance_t0(net_path, tm_path, scenario_path)
    net = load_network(net_path)
    r_inv = invert_r(compute_r(net))

    tm_data = JSON3.read(read(tm_path, String))
    demands = [(id = i - 1, s = net.json_to_vertex[Int(d.s)], t = net.json_to_vertex[Int(d.t)],
                v0 = Float64(d.v[1])) for (i, d) in enumerate(tm_data.demands)]

    sc_data = JSON3.read(read(scenario_path, String))
    max_seg = Int(sc_data.max_segments)

    return InstanceData(net, r_inv, demands, max_seg)
end

# ===========================================================================
# STEP 4 — Build & solve the model, t = 0 only (no budget constraint)
# ===========================================================================
function solve_t0(data::InstanceData; time_limit = 900.0)
    n = nv(data.net.graph)
    D = data.demands
    numD = length(D)

    model = Model(HiGHS.Optimizer)
    set_optimizer_attribute(model, "time_limit", time_limit)
    set_silent(model)

    @variable(model, x[d = 1:numD, i = 1:n, j = 1:n; i != j], Bin)
    @variable(model, lambda_max >= 0)

    # Flow conservation (1)
    for d in 1:numD
        s, t = D[d].s, D[d].t
        for i in 1:n
            rhs = i == s ? 1 : (i == t ? -1 : 0)
            @constraint(model,
                sum(x[d, i, j] for j in 1:n if j != i) -
                sum(x[d, j, i] for j in 1:n if j != i) == rhs)
        end
    end

    # Number of segments (2)
    for d in 1:numD
        @constraint(model, sum(x[d, i, j] for i in 1:n, j in 1:n if i != j) <= data.max_seg)
    end

    # Load constraint (3) — no budget constraint (4) at t=0
    for (u, v) in keys(data.net.capacity)
        entries = get(data.r_inv, (u, v), Tuple{Int,Int,Float64}[])
        isempty(entries) && continue
        @constraint(model,
            sum(entries[k][3] * D[d].v0 * x[d, entries[k][1], entries[k][2]]
                for d in 1:numD, k in eachindex(entries)) <= lambda_max * data.net.capacity[(u, v)])
    end

    @objective(model, Min, lambda_max)
    optimize!(model)
    return model, x, lambda_max
end

# ===========================================================================
# STEP 4bis — Export the solution as SR-paths (toy-srpaths.json format)
# ===========================================================================

function trace_waypoints(net::NetworkGraph, s::Int, dst::Int, selected::Function)
    n = nv(net.graph)

    prev    = fill(0, n)
    visited = falses(n)
    visited[s] = true
    queue = [s]
    found = false
    while !isempty(queue) && !found
        u = popfirst!(queue)
        for v in 1:n
            v == u && continue
            if !visited[v] && selected(u, v)
                visited[v] = true
                prev[v] = u
                if v == dst
                    found = true
                    break
                end
                push!(queue, v)
            end
        end
    end
    found || error("no path found from s=$s to t=$dst among the segments selected for this demand")

    # Reconstruct the path s -> ... -> dst by walking predecessor pointers,
    # then keep only the INTERMEDIATE nodes (s and dst excluded), converted
    # back to JSON node ids — this is exactly the `w` field of srpaths.json.
    path = Int[dst]
    cur = dst
    while cur != s
        cur = prev[cur]
        pushfirst!(path, cur)
    end
    return [net.vertex_to_json[v] for v in path[2:end-1]]
end

# Builds the list of (d, t, w) entries for a model solved with `solve_t0`
# (x indexed as x[d,i,j]). Empty waypoint lists are skipped, per the spec:
# "When a waypoint list is empty, the entry ... can be omitted from the file."
function extract_srpaths_t0(data::InstanceData, x; time_step::Int = 0)
    entries = NamedTuple[]
    for (idx, d) in enumerate(data.demands)
        selected(i, j) = value(x[idx, i, j]) > 0.5
        w = trace_waypoints(data.net, d.s, d.t, selected)
        isempty(w) && continue
        push!(entries, (d = d.id, t = time_step, w = w))
    end
    return entries
end

# Writes {"srpaths": [ {"d":.., "t":.., "w":[..]}, ... ]} to disk, matching
# the toy-srpaths.json format from section 5.2.1.
function write_srpaths(entries, path::AbstractString)
    open(path, "w") do io
        JSON3.write(io, (srpaths = entries,))
    end
end

# ===========================================================================
# STEP 5 — Batch experiments over Set A, t = 0 only
# ===========================================================================
function run_setA_t0(folder::AbstractString; ids = 1:20, time_limit = 900.0)
    results = NamedTuple[]
    for i in ids
        tag = @sprintf("setA-%02d", i)
        data = load_instance_t0(joinpath(folder, "$tag-net.json"),
                                    joinpath(folder, "$tag-tm.json"),
                                    joinpath(folder, "$tag-scenario.json"))
        model, x, lambda_max = solve_t0(data; time_limit = time_limit)

        status = termination_status(model)
        stat_str = status == MOI.OPTIMAL ? "Optimal" :
                    status == MOI.INFEASIBLE ? "Infeasible" : "Not Optimal"
        obj = try objective_value(model) catch; NaN end
        bnd = try objective_bound(model) catch; NaN end
        gap = (isfinite(obj) && obj != 0) ? 1.0 - bnd / obj : NaN

        push!(results, (instance = tag,
                            V = nv(data.net.graph), E = ne(data.net.graph), D = length(data.demands),
                            status = stat_str, objective = obj, lower_bound = bnd,
                            gap = gap, cpu_time = solve_time(model)))
        println(results[end])
    end
    return results
end

function print_table(results)
    @printf("%-10s %6s %6s %6s %10s %10s %10s %8s %8s\n",
        "Instance","V","E","D","Status","Obj","LB","Gap(%)","CPU(s)")
    for r in results
        @printf("%-10s %6d %6d %6d %10s %10.4f %10.4f %8.3f %8.2f\n",
            r.instance, r.V, r.E, r.D, r.status, r.objective, r.lower_bound, 100 * r.gap, r.cpu_time)
    end
end

# ===========================================================================
# STEP 6 — Edge failures & recomputation for t = 1
# ===========================================================================
# Reads the *entire* scenario.json: max_segments (already used in Step 3),
# the reconfiguration budget kappa(t), and the list of failed link-ids per
# time period. Per the official ROADEF subject (section 5.1.3), this list is
# under the "interventions" key (fallback to "failures" kept for safety).
function load_scenario_full(path::AbstractString)
    data = JSON3.read(read(path, String))
    max_seg = Int(data.max_segments)

    # kappa(t): reconfiguration budget allowed between t-1 and t
    budget = Dict{Int,Int}()
    if haskey(data, :budget)
        for b in data.budget
            budget[Int(b.t)] = Int(b.value)
        end
    end

    # q(t): ids of the physical links that are down at time period t
    failures = Dict{Int,Vector{Int}}()
    fkey = haskey(data, :interventions) ? :interventions : :failures
    if haskey(data, fkey)
        for f in data[fkey]
            failures[Int(f.t)] = Int.(f.links)
        end
    end

    return (max_segments = max_seg, budget = budget, failures = failures)
end

# Builds a NEW NetworkGraph in which every arc whose link-id is in
# `down_ids` has been physically removed with rem_edge! — together with its
# entry in metric / capacity / id_to_arc, so weight_matrix() and compute_r()
# never see it again. The original `net` (t=0) is left untouched.
function degrade_network(net::NetworkGraph, down_ids::Vector{Int})
    g2        = copy(net.graph)
    metric2   = copy(net.metric)
    capacity2 = copy(net.capacity)
    id2arc2   = copy(net.id_to_arc)

    for id in down_ids
        haskey(id2arc2, id) || continue           # id already invalid / unknown
        (u, v) = id2arc2[id]
        rem_edge!(g2, u, v)
        delete!(metric2, (u, v))
        delete!(capacity2, (u, v))
        delete!(id2arc2, id)
    end

    return NetworkGraph(g2, net.json_to_vertex, net.vertex_to_json, metric2, capacity2, id2arc2)
end

# Everything needed to extend the model to t = 1:
#   - net1      : degraded NetworkGraph (failed links removed)
#   - r_inv1    : r(i,j,a,1), arc-indexed, recomputed from scratch on net1
#   - v1        : v1[d] = volume of demand d at t = 1 (aligned with data.demands)
#   - kappa1    : reconfiguration budget kappa(1)
struct InstanceDataT1
    net1::NetworkGraph
    r_inv1::Dict{Tuple{Int,Int},Vector{Tuple{Int,Int,Float64}}}
    v1::Vector{Float64}
    kappa1::Int
end

function load_instance_t1(tm_path, scenario_path, net0::NetworkGraph)
    sc = load_scenario_full(scenario_path)

    down_ids = get(sc.failures, 1, Int[])          # links down at t = 1
    net1     = degrade_network(net0, down_ids)
    r_inv1   = invert_r(compute_r(net1))           # Step 2 re-applied on the degraded graph

    tm_data = JSON3.read(read(tm_path, String))
    v1 = [Float64(d.v[2]) for d in tm_data.demands] # 2nd value of v() = volume at t=1

    kappa1 = get(sc.budget, 1, 0)

    return InstanceDataT1(net1, r_inv1, v1, kappa1)
end

# Convenience wrapper: loads t=0 (Step 3) AND t=1 (Step 6) in one call, ready
# to be fed to the t=0/t=1 JuMP model of Step 7.
function load_instance_t0_t1(net_path, tm_path, scenario_path)
    data0 = load_instance_t0(net_path, tm_path, scenario_path)
    data1 = load_instance_t1(tm_path, scenario_path, data0.net)
    return data0, data1
end

# ===========================================================================
# STEP 7 — Combined model for t = 0 AND t = 1, with reconfiguration budget
# ===========================================================================
# x[d,i,j,t] = 1 if demand d uses segment (i,j) at time period t ∈ {0,1}.
# y[d,i,j]  ≥ 0 linearizes |x[d,i,j,1] − x[d,i,j,0]| (the classic MILP trick
#               for absolute values: y ≥ a−b AND y ≥ b−a forces y ≥ |a−b|;
#               since the constraint (4) below only ever pushes y DOWN
#               (never up), the solver naturally sets y = |a−b| at the optimum).
function solve_t0_t1(data0::InstanceData, data1::InstanceDataT1; time_limit = 1800.0)
    n = nv(data0.net.graph)
    D = data0.demands
    numD = length(D)

    model = Model(HiGHS.Optimizer)
    set_optimizer_attribute(model, "time_limit", time_limit)
    set_silent(model)

    @variable(model, x[d = 1:numD, i = 1:n, j = 1:n, t = 0:1; i != j], Bin)
    @variable(model, y[d = 1:numD, i = 1:n, j = 1:n; i != j] >= 0)
    @variable(model, lambda_max >= 0)

    # Flow conservation (1) — applied separately at t=0 and t=1
    for t in 0:1, d in 1:numD
        s, dst = D[d].s, D[d].t
        for i in 1:n
            rhs = i == s ? 1 : (i == dst ? -1 : 0)
            @constraint(model,
                sum(x[d, i, j, t] for j in 1:n if j != i) -
                sum(x[d, j, i, t] for j in 1:n if j != i) == rhs)
        end
    end

    # Number of segments (2) — applied separately at t=0 and t=1
    for t in 0:1, d in 1:numD
        @constraint(model, sum(x[d, i, j, t] for i in 1:n, j in 1:n if i != j) <= data0.max_seg)
    end

    # Load constraint (3) at t=0 — intact network, r(i,j,a,0), v(d,0)
    for (u, v) in keys(data0.net.capacity)
        entries = get(data0.r_inv, (u, v), Tuple{Int,Int,Float64}[])
        isempty(entries) && continue
        @constraint(model,
            sum(entries[k][3] * D[d].v0 * x[d, entries[k][1], entries[k][2], 0]
                for d in 1:numD, k in eachindex(entries)) <= lambda_max * data0.net.capacity[(u, v)])
    end

    # Load constraint (3) at t=1 — degraded network, r(i,j,a,1), v(d,1)
    for (u, v) in keys(data1.net1.capacity)
        entries = get(data1.r_inv1, (u, v), Tuple{Int,Int,Float64}[])
        isempty(entries) && continue
        @constraint(model,
            sum(entries[k][3] * data1.v1[d] * x[d, entries[k][1], entries[k][2], 1]
                for d in 1:numD, k in eachindex(entries)) <= lambda_max * data1.net1.capacity[(u, v)])
    end

    # Linearize |x(t=1) − x(t=0)| for every (d,i,j)
    for d in 1:numD, i in 1:n, j in 1:n
        i == j && continue
        @constraint(model, y[d, i, j] >= x[d, i, j, 1] - x[d, i, j, 0])
        @constraint(model, y[d, i, j] >= x[d, i, j, 0] - x[d, i, j, 1])
    end

    # Reconfiguration budget (4): total number of changed segments ≤ kappa(1)
    @constraint(model,
        sum(y[d, i, j] for d in 1:numD, i in 1:n, j in 1:n if i != j) <= data1.kappa1)

    # Objective (5): minimize the worst-case MLU across BOTH time periods.
    # Because lambda_max appears in every load constraint at both t=0 and
    # t=1, minimizing it forces lambda_max = max(MLU_0, MLU_1) at the optimum
    # (standard "epigraph" trick — no need for two separate variables).
    @objective(model, Min, lambda_max)

    optimize!(model)
    return model, x, y, lambda_max
end

# ===========================================================================
# STEP 8 — Batch experiments over Set A, combined t=0/t=1 model
# ===========================================================================
function run_setA_t0_t1(folder::AbstractString; ids = 1:20, time_limit = 1800.0)
    results = NamedTuple[]
    for i in ids
        tag = @sprintf("setA-%02d", i)
        net_path      = joinpath(folder, "$tag-net.json")
        tm_path       = joinpath(folder, "$tag-tm.json")
        scenario_path = joinpath(folder, "$tag-scenario.json")

        data0, data1 = load_instance_t0_t1(net_path, tm_path, scenario_path)
        model, x, y, lambda_max = solve_t0_t1(data0, data1; time_limit = time_limit)

        status = termination_status(model)
        stat_str = status == MOI.OPTIMAL ? "Optimal" :
                    status == MOI.INFEASIBLE ? "Infeasible" : "Not Optimal"
        obj = try objective_value(model) catch; NaN end
        bnd = try objective_bound(model) catch; NaN end
        gap = (isfinite(obj) && obj != 0) ? 1.0 - bnd / obj : NaN

        push!(results, (instance = tag,
                            V = nv(data0.net.graph), E = ne(data0.net.graph), D = length(data0.demands),
                            status = stat_str, objective = obj, lower_bound = bnd,
                            gap = gap, cpu_time = solve_time(model)))
        println(results[end])
    end
    return results
end

function print_table_dynamic(results)
    @printf("%-10s %6s %6s %6s %10s %10s %10s %8s %8s\n",
        "Instance","V","E","D","Status","MaxMLU","LB","Gap(%)","CPU(s)")
    for r in results
        @printf("%-10s %6d %6d %6d %10s %10.4f %10.4f %8.3f %8.2f\n",
            r.instance, r.V, r.E, r.D, r.status, r.objective, r.lower_bound, 100 * r.gap, r.cpu_time)
    end
end