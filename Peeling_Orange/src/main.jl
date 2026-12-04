# main.jl
include("helpers.jl")

toy_dir = "setA"   # folder containing toy-net.json, toy-tm.json, toy-scenario.json
net_path      = joinpath(toy_dir, "setA-01-net.json")
tm_path       = joinpath(toy_dir, "setA-01-tm.json")
scenario_path = joinpath(toy_dir, "setA-01-scenario.json")

# ---------------------------------------------------------------------------
# SANITY TEST — Step 1
# ---------------------------------------------------------------------------
println("== Step 1 sanity test ==")
net = load_network(net_path)
@assert nv(net.graph) == 20   "expected 20 nodes in toy instance"
@assert ne(net.graph) == 80  "expected 80 directed arcs in toy instance"

v0 = net.json_to_vertex[0]
v1 = net.json_to_vertex[1]
a = edge_attributes(net, v0, v1)
println("Step 1 OK — nv=$(nv(net.graph)), ne=$(ne(net.graph)), edge(v0,v1)=$a")

# ---------------------------------------------------------------------------
# SANITY TEST — Step 3
println("\n== Step 3 sanity test (Set A instance) ==")
data = load_instance_t0(net_path, tm_path, scenario_path)

# structural checks — no hardcoded "correct" values, since we don't have a reference solution
@assert length(data.demands) == 40  "expected 40 demands in this tm.json"
@assert data.max_seg == 6           "expected max_segments = 6 in this scenario.json"

n = nv(data.net.graph)
for d in data.demands
    @assert 1 <= d.s <= n  "demand source $(d.s) out of vertex range"
    @assert 1 <= d.t <= n  "demand target $(d.t) out of vertex range"
    @assert d.s != d.t     "demand $(d.id) has equal source and target"
    @assert d.v0 >= 0      "demand $(d.id) has negative volume at t=0"
end

println("Step 3 OK — $(length(data.demands)) demands, max_seg=$(data.max_seg), n=$n vertices")


# ---------------------------------------------------------------------------
# SANITY TEST — Step 4  (expected optimum from Section 4.4: MLU = 0.375)
# ---------------------------------------------------------------------------
println("\n== Step 4 sanity test ==")
model, x, lambda_max = solve_t0(data; time_limit = 900.0)
@assert termination_status(model) == MOI.OPTIMAL "toy instance should solve to optimality quickly"
println("lambda_max (max_seg=$(data.max_seg)) = ", value(lambda_max), "  (paper reports optimal solution reaches 0.375)")

# --- DEBUG A: which physical arc(s) are the bottleneck at the optimum? ---
println("\n-- Debug A: top loaded arcs --")
loads = Dict{Tuple{Int,Int},Float64}()
for (u, v) in keys(data.net.capacity)
    entries = get(data.r_inv, (u, v), Tuple{Int,Int,Float64}[])
    isempty(entries) && continue
    load = sum(entries[k][3] * data.demands[d].v0 * value(x[d, entries[k][1], entries[k][2]])
               for d in 1:length(data.demands), k in eachindex(entries))
    loads[(u, v)] = load / data.net.capacity[(u, v)]
end
for (arc, ratio) in sort(collect(loads), by = p -> -p[2])[1:min(5, length(loads))]
    u, v = arc
    println("  ", data.net.vertex_to_json[u], " -> ", data.net.vertex_to_json[v],
            "   ratio = ", round(ratio, digits = 4))
end

# --- DEBUG B: is max_segments=6 the bottleneck? try with no limit ---
println("\n-- Debug B: same instance, max_seg forced to 20 --")
data_relaxed = InstanceData(data.net, data.r_inv, data.demands, 20)
model2, x2, lambda_max2 = solve_t0(data_relaxed; time_limit = 900.0)
println("lambda_max (max_seg=20) = ", value(lambda_max2))

# --- DEBUG C: cross-check the shortest-path engine against the known value ---
println("\n-- Debug C: shortest-path distance v0 -> v5 (expected 200) --")
W_dbg = weight_matrix(net)
s0 = net.json_to_vertex[0]
t5 = net.json_to_vertex[5]
dist_dbg, sigma_dbg = dijkstra_counts(net.graph, s0, W_dbg)
println("distance(v0, v5) = ", dist_dbg[t5], "   sigma(v0,v5) = ", sigma_dbg[t5])

# --- DEBUG D: aggregate demand vs. aggregate capacity (very coarse sanity bound) ---
println("\n-- Debug D: aggregate volumes --")
total_v0 = sum(d.v0 for d in data.demands)
total_cap = sum(values(data.net.capacity))
println("sum of v(d,0) over all demands = ", total_v0)
println("sum of capacity over all arcs  = ", total_cap)

println("Step 4 OK (diagnostics printed above — see chat for how to interpret them)")

# ---------------------------------------------------------------------------
# SANITY TEST — Step 4bis (export solution as SR-paths / srpaths.json)
# ---------------------------------------------------------------------------
println("\n== SR-paths export test ==")
entries = extract_srpaths_t0(data, x; time_step = 0)
for e in entries
    println("  d=$(e.d)  t=$(e.t)  w=$(e.w)")
end
write_srpaths(entries, "srpaths_out.json")
println("Wrote srpaths_out.json (", length(entries), " non-empty entries)")

# ---------------------------------------------------------------------------
# SANITY TEST — Step 5  (small run first, then full Set A)
# ---------------------------------------------------------------------------
println("\n== Step 5 sanity test (2 instances) ==")
setA_dir = toy_dir   # reuse the same folder as steps 1–4 (was hardcoded to "data/setA" before — fixed)
results_sample = run_setA_t0(setA_dir; ids = 7:8, time_limit = 900.0)
print_table(results_sample)
# manually cross-check results_sample[1].V/.E/.D against the raw setA-01-net.json /
#setA-01-tm.json before trusting the full batch below

#println("\n== Step 5 full run ==")
#results = run_setA_t0(setA_dir; ids = 7:10, time_limit = 900.0)
#print_table(results)

# ---------------------------------------------------------------------------
# SANITY TEST — Step 6 (edge failures & recomputation at t = 1)
# ---------------------------------------------------------------------------
println("\n== Step 6 sanity test ==")
data0, data1 = load_instance_t0_t1(net_path, tm_path, scenario_path)

# the degraded graph must have strictly fewer arcs than the intact one
# (unless scenario.json declares zero failures at t=1 for this instance)
println("ne(net0) = ", ne(data0.net.graph), "   ne(net1) = ", ne(data1.net1.graph))
@assert ne(data1.net1.graph) <= ne(data0.net.graph) "degraded graph cannot have MORE arcs than the nominal one"

# v1 must be aligned with the demand list and non-negative
@assert length(data1.v1) == length(data0.demands) "v(d,1) must have one entry per demand"
@assert all(v -> v >= 0, data1.v1) "negative traffic volume found at t=1"

println("kappa(1) = ", data1.kappa1)
println("Step 6 OK — |demands| = $(length(data0.demands)), kappa(1) = $(data1.kappa1)")

# ---------------------------------------------------------------------------
# SANITY TEST — Step 7 (combined t=0/t=1 model with reconfiguration budget)
# ---------------------------------------------------------------------------
println("\n== Step 7 sanity test ==")
model7, x7, y7, lambda_max7 = solve_t0_t1(data0, data1; time_limit = 1800.0)
println("status = ", termination_status(model7))
println("lambda_max (t0/t1 combined) = ", value(lambda_max7))
# combined MLU can only be >= the t=0-only MLU from Step 4, since the model
# now has MORE constraints to satisfy (t=1 load + budget), never fewer
println("(for comparison, t=0-only MLU from Step 4 was ", value(lambda_max), ")")

nb_changed = sum(value(y7[d, i, j]) for d in 1:length(data0.demands), i in 1:nv(data0.net.graph),
                    j in 1:nv(data0.net.graph) if i != j)
println("segments actually changed between t=0 and t=1 = ", round(nb_changed, digits=2),
        "  (budget kappa(1) = ", data1.kappa1, ")")
println("Step 7 OK")

# ---------------------------------------------------------------------------
# SANITY TEST — Step 8 (batch t=0/t=1 across Set A, small sample first)
# ---------------------------------------------------------------------------
println("\n== Step 8 sanity test (2 instances) ==")
results_dyn_sample = run_setA_t0_t1(setA_dir; ids = 1:2, time_limit = 1800.0)
print_table_dynamic(results_dyn_sample)

println("\n== Step 8 full run ==")
results_dyn = run_setA_t0_t1(setA_dir; ids = 1:20, time_limit = 1800.0)
print_table_dynamic(results_dyn)