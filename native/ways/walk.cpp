#include "walk.h"
#include <algorithm>
#include <godot_cpp/classes/geometry2d.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/templates/sort_array.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
using namespace godot;

static bool hit(const std::vector<int> &l, int v) { return std::find(l.begin(), l.end(), v) != l.end(); }

// ---------------------------------------------------------------- the map

int RioWalk::add(V2 at, double h, int k) {
	p.push_back(at);
	y.push_back((float)h);
	nb.emplace_back();
	pz.push_back(k);
	return (int)p.size() - 1;
}

void RioWalk::link(int a, int b, double slope) {
	float e = (float)(dist(p[a], p[b]) * 1.0 + std::fabs((double)y[a] - (double)y[b]) * climb), s = (float)slope;
	nb[a].to.push_back(b); nb[a].e.push_back(e); nb[a].s.push_back(s);
	nb[b].to.push_back(a); nb[b].e.push_back(e); nb[b].s.push_back(s);
}

void RioWalk::unlink(int a, int b) {
	for (int t = 0; t < 2; t++) {
		Next &N = nb[t ? b : a];
		auto at = std::find(N.to.begin(), N.to.end(), t ? a : b);
		if (at == N.to.end()) continue;
		size_t i = at - N.to.begin();
		N.to.erase(at);
		N.e.erase(N.e.begin() + i);
		N.s.erase(N.s.begin() + i);
	}
}

double RioWalk::lane_y(int first, const std::vector<float> &cum, double s) const {
	const int n = (int)cum.size();
	int i = 1;
	while (i < n - 1 && (double)cum[i] < s) i++;
	double t = clampd((s - cum[i - 1]) / maxd((double)cum[i] - (double)cum[i - 1], 0.0001), 0.0, 1.0);
	return lerpd(y[first + i - 1], y[first + i], t);
}

bool RioWalk::through_ramp(V2 a, V2 b) const {
	for (const Shape &R : ramped)
		if (R.box.intersects(R2(a, V2()).expand(b), true)) {
			const size_t n = R.poly.size();
			for (size_t i = 0; i < n; i++) if (crosses(a, b, R.poly[i ? i - 1 : n - 1], R.poly[i], nullptr)) return true;
			if (in_poly(mul(a + b, 0.5), R.poly)) return true;
		}
	return false;
}

void RioWalk::join_lanes() {
	std::vector<int> lane_of;
	std::vector<int> ends;                             // R1: 0 = no ramp's point (GDScript: not in the list)
	bool any_ends = false, any_steps = false;
	auto end = [&](int i, int v) { ends[i] = v; any_ends = true; };
	for (size_t li = 0; li < L.size(); li++) {
		const Lane &l = L[li];
		any_steps = any_steps || l.steps;
		const int first = (int)p.size(), n = (int)l.pts.size();
		for (int i = 0; i < n; i++) {
			add(l.pts[i], i < (int)l.ys.size() ? l.ys[i] : 0.0, -1);
			lane_of.push_back((int)li);
			ends.push_back(0);
		}
		std::vector<float> cum = { 0.0f };
		for (int i = 1; i < n; i++) cum.push_back((float)((double)cum[i - 1] + dist(l.pts[i], l.pts[i - 1])));
		for (int i = 1; i < n; i++) {
			double mid = ((double)cum[i - 1] + (double)cum[i]) * 0.5;
			double s0 = maxd(0.0, mid - cart_span * 0.5), s1 = mind(cum[n - 1], mid + cart_span * 0.5);
			double g = std::fabs(lane_y(first, cum, s1) - lane_y(first, cum, s0)) / maxd(s1 - s0, 0.01);
			if (l.has_ramp) g = l.ramp[i - 1] == 1 ? 0.0 : mind(g, std::fabs((double)y[first + i] - (double)y[first + i - 1]) / maxd((double)cum[i] - (double)cum[i - 1], 0.01));
			if (l.has_cut && (l.cut[i - 1] == 1 || l.cut[i] == 1)) continue;
			link(first + i - 1, first + i, l.cart ? 0.0 : g);
		}
		if (l.has_cut)
			for (int i = 0; i < n; i++)
				if (l.cut[i] == 1) { inner.push_back(first + i); end(first + i, -1); }
		if (l.only_ends) {
			for (int i = 1; i < n - 1; i++) { inner.push_back(first + i); end(first + i, -1); }
			end(first, 1);
			end(first + n - 1, l.ground ? 2 : 1);
			if (!l.both_ends) {
				tips.push_back(first);
				if (!l.ground) tips.push_back(first + n - 1);
			}
		}
		if (l.closed && n > 2) {
			const int z = (int)p.size() - 1;
			link(first, z, std::fabs((double)y[first] - (double)y[z]) / maxd(dist(p[first], p[z]), 0.01));
		}
	}
	std::unordered_map<int64_t, std::vector<int>> buckets;
	auto cell = [&](V2 q, int dx, int dz) { return sq((int64_t)floor(q.x / join) + dx, (int64_t)floor(q.y / join) + dz); };
	for (size_t i = 0; i < p.size(); i++) buckets[cell(p[i], 0, 0)].push_back((int)i);
	for (int i = 0; i < (int)p.size(); i++)
		for (int dx = -1; dx <= 1; dx++)
			for (int dz = -1; dz <= 1; dz++) {
				auto b = buckets.find(cell(p[i], dx, dz));
				if (b == buckets.end()) continue;
				for (int j : b->second) {
					if (j <= i || lane_of[j] == lane_of[i]) continue;
					const Lane &A = L[lane_of[i]], &B = L[lane_of[j]];
					if (!(dist(p[i], p[j]) <= (A.apart || B.apart ? 0.05 : join))) continue;
					if (!ramped.empty() && through_ramp(p[i], p[j])) continue;
					const bool foot = ends[i] == 2 || ends[j] == 2;
					const double up = std::fabs((double)y[i] - (double)y[j]);
					if (any_ends && (ends[i] || ends[j]) && (ends[i] < 0 || ends[j] < 0 || up > (foot ? join_up : tip))) continue;
					double g = -1.0;
					if (foot && up > tip) g = up / maxd(0.01, dist(p[i], p[j]));
					if (any_steps && (A.steps || B.steps) && up > 0.3) g = up / maxd(0.01, dist(p[i], p[j]));
					link(i, j, g);
				}
			}
}

void RioWalk::nets() {
	net.assign(p.size(), -1);
	net_first.clear();
	std::vector<int> todo;
	for (int i = 0; i < (int)p.size(); i++) {
		if (net[i] >= 0) continue;
		const int n = (int)net_first.size();
		net_first.push_back(i);
		net[i] = n;
		todo.push_back(i);
		while (!todo.empty()) {
			int c = todo.back();
			todo.pop_back();
			for (int j : nb[c].to) if (net[j] < 0) { net[j] = n; todo.push_back(j); }
		}
	}
}

// the first point that has this point's network number (GDScript: _net.find)
int RioWalk::net_first_of(int i) const { return (int)(std::find(net.begin(), net.end(), net[i]) - net.begin()); }

double RioWalk::step_slope(int a, int b) const {
	double up = std::fabs((double)y[a] - (double)y[b]);
	return up <= o_step ? -1.0 : up / mind(1.0, maxd(0.3, dist(p[a], p[b])));
}

struct Near { int i; double far; };
struct ByFar { bool operator()(const Near &a, const Near &b) const { return a.far < b.far; } };

void RioWalk::open_grounds(const Array &piazzas) {
	const int n_lane = (int)p.size();
	const std::vector<int> none;
	G.resize(Z.size());
	for (int k = 0; k < (int)Z.size(); k++) {
		Dictionary z = piazzas[k];
		Ground &g = G[k];
		ground_of(g, z);
		if (g.outline.size() < 3) continue;
		std::vector<std::pair<int, V2>> gates;
		int i0 = 0;
		R2 box(g.outline[0], V2());
		for (V2 q : g.outline) box = box.expand(q);
		box = box.grow((float)o_reach);
		for (const Lane &l : L) {
			const int i1 = i0 + (int)l.pts.size();
			if (l.apart) { i0 = i1; continue; }
			std::vector<Near> run;
			double level = Z[k].level;
			if (l.ground) level = mind(level, kerb_over);
			for (int i = i0; i <= i1; i++) {
				double far = INFD;
				if (i < i1 && pz[i] != -2 && box.has_point(p[i]) && std::fabs((double)y[i] - g.y) <= (l.has_led ? by_foot(l, p[i], level) : level)) far = away(g, p[i]);
				if (far <= o_reach && !(l.only_ends && i > i0 && i < i1 - 1)) { run.push_back({ i, far }); continue; }
				if (run.empty()) continue;
				std::vector<Near> near;
				for (const Near &r : run) if (r.far <= o_touch) near.push_back(r);
				if (near.empty()) {
					SortArray<Near, ByFar> sorter;
					sorter.sort(run.data(), run.size());
					near.push_back(run[0]);
				}
				V2 last(INFINITY, INFINITY);
				for (size_t r = 0; r < near.size(); r++) {
					V2 at = p[near[r].i];
					if (r == 0 || r == near.size() - 1 || dist(at, last) >= o_along) {
						gates.push_back({ near[r].i, near[r].far <= 0.0 ? at : onto(g, at) });
						last = at;
					}
				}
				run.clear();
			}
			if (l.pts.size() > 1 && !l.only_ends)
				for (int i = i0; i < i1 - 1; i++)
					if (box.has_point(p[i]) && std::fabs((double)y[i] - g.y) <= o_level && has(g, p[i]) && !sees(g, p[i], p[i + 1], inside(g, p[i]), inside(g, p[i + 1]))) unlink(i, i + 1);
			i0 = i1;
		}
		Array stairs = z.get("stairs", Array());
		for (int s = 0; s < stairs.size(); s++) {
			Array st = stairs[s];
			V2 at = st[0];
			double h = st[1];
			int foot = add(at, h, -1);
			gates.push_back({ foot, onto(g, (Vector2)st[2], 0.5) });
			for (int i = 0; i < n_lane; i++) if (dist(p[i], at) <= join && std::fabs((double)y[i] - h) < 1.0) link(i, foot, -1.0);
		}
		g.first = (int)p.size();
		const int nc = (int)g.corners.size();
		for (V2 c : g.corners) add(c, g.y, k);
		for (int i = 0; i < nc; i++)
			for (int j = i + 1; j < nc; j++) {
				V2 d = g.corners[j] - g.corners[i];
				if (taut(g, i, d) && taut(g, j, d) && sees(g, g.corners[i], g.corners[j], none, none)) link(g.first + i, g.first + j, 0.0);
			}
		std::vector<std::vector<int>> ins;
		for (auto &gt : gates) {
			int id = gt.first;
			if (gt.second != p[id]) {
				id = add(gt.second, g.y, k);
				link(gt.first, id, step_slope(gt.first, id));
			}
			g.gates.push_back(id);
			ins.push_back(inside(g, p[id]));
		}
		const int ng = (int)g.gates.size();
		for (int a = 0; a < ng; a++) {
			const int ia = g.gates[a];
			bool some = false;
			for (int i = 0; i < nc; i++)
				if (taut(g, i, p[ia] - g.corners[i]) && sees(g, p[ia], g.corners[i], ins[a], none)) {
					link(ia, g.first + i, step_slope(ia, g.first + i));
					some = true;
				}
			for (int b = 0; b < ng; b++)
				if (b != a && sees(g, p[ia], p[g.gates[b]], ins[a], ins[b])) {
					some = true;
					if (b > a) link(ia, g.gates[b], step_slope(ia, g.gates[b]));
				}
			if (!some && ng + nc > 1) {
				shut_in(p[ia]);
				for (int b = 0; b < ng; b++) if (b != a) link(ia, g.gates[b], -1.0);
				for (int i = 0; i < nc; i++) link(ia, g.first + i, -1.0);
			}
		}
		g.spot_first = (int)p.size();
		if (z.has("spots")) g.spots = poly_of(z["spots"]);
		for (V2 s : g.spots) add(s, g.y, k);
	}
}

void RioWalk::join_far() {
	const std::vector<int> none;
	bool again = false;
	struct Best { int kind, id; double up; int i; };
	for (int k = 0; k < (int)G.size(); k++) {
		Ground &g = G[k];
		if (g.outline.size() < 3 || !Z[k].far) continue;
		std::vector<char> mine(net_first.size(), 0);
		for (int a : g.gates) mine[net[a]] = 1;
		std::vector<Best> best;                          // in the order they were found
		int n = 0;
		for (const Lane &l : L) {
			if (l.apart) break;
			n += (int)l.pts.size();
		}
		for (int i = 0; i < n; i++) {
			if (pz[i] == -2 || mine[net[i]] || dist(p[i], Z[k].at) > 60.0 || !on_piazza(p[i], k)) continue;
			double up = std::fabs((double)y[i] - g.y);
			Best *was = nullptr;
			for (Best &b : best) if (b.id == net[i]) was = &b;
			if (!was) best.push_back({ 0, net[i], up, i });
			else if (up < was->up) { was->up = up; was->i = i; }
		}
		int n0 = 0;
		for (const Lane &l : L) {
			const int n1 = n0 + (int)l.pts.size();
			bool own = l.pier, picked = false;
			double pick_up = 0;
			int pick = -1;
			for (int i = n0; i < (own ? n0 : n1); i++) {
				bool joined = !mine[net[i]] || hit(g.gates, i);
				if (!joined) for (int j : nb[i].to) if (pz[j] == k && hit(g.gates, j)) { joined = true; break; }
				if (joined) { own = true; break; }
				double up = std::fabs((double)y[i] - g.y);
				if (up <= (l.has_led ? by_foot(l, p[i], o_low) : o_low) && dist(p[i], Z[k].at) <= 60.0 && (!picked || up < pick_up) && on_piazza(p[i], k)) {
					picked = true;
					pick_up = up;
					pick = i;
				}
			}
			if (!own && picked) best.push_back({ 1, -1, pick_up, pick });
			n0 = n1;
		}
		for (const Best &b : best) {
			V2 q = onto(g, p[b.i]);
			std::vector<int> kq = inside(g, q);
			for (int c = 0; c < (int)g.corners.size(); c++) if (sees(g, q, g.corners[c], kq, none)) link(b.i, g.first + c, b.up);
			const std::vector<int> gates = g.gates;
			for (int a : gates) if (sees(g, q, p[a], kq, inside(g, p[a]))) link(b.i, a, b.up);
			g.gates.push_back(b.i);
			again = true;
		}
	}
	if (again) nets();
	for (Ground &g : G) {
		int n = !g.gates.empty() ? net[g.gates[0]] : !g.corners.empty() ? net[g.first] : -1;
		if (n >= 0) for (size_t i = 0; i < g.spots.size(); i++) net[g.spot_first + i] = n;
	}
}

double RioWalk::rim_of(const Piazza &z, double ang) {
	if (z.has_rim) return z.rim[(int64_t)std::round(fposmodd(ang, TAUD) / TAUD * (double)z.rim.size()) % (int64_t)z.rim.size()];
	return z.edge_r;
}

bool RioWalk::on_piazza(V2 at, int k) const {
	const Piazza &z = Z[k];
	if (z.has_outline) return away(G[k], at) <= maxd(0.0, piazza_edge);
	V2 d = at - z.at;
	return len(d) <= rim_of(z, atan2f(d.y, d.x)) + maxd(0.0, piazza_edge);
}

static std::vector<uint8_t> bytes(const Variant &v) {
	PackedByteArray a = v;
	return std::vector<uint8_t>(a.ptr(), a.ptr() + a.size());
}

Dictionary RioWalk::build(const Ref<RioWorld> &world, const Array &lanes, const Array &piazzas, const Dictionary &N, bool dry_feet) {
	W = world;
	dry_on = dry_feet;
	climb = N["climb"]; off_lane = N["off_lane"]; join = N["join"]; max_off = N["max_off_lane"]; cart_span = N["cart_span"]; piazza_edge = N["piazza_edge"]; tip = N["ramp_ends"];
	join_up = N["join_up"]; kerb_over = N["kerb_over"];
	o_reach = N["reach"]; o_level = N["level"]; o_touch = N["touch"]; o_along = N["along"]; o_step = N["step"]; o_low = N["low_join"]; o_inset = N["inset"];
	o_clear = N["clear"]; o_corner = N["corner"]; o_beside = N["beside"];
	tries_most = (int)(double)N["tries"];
	int n_all = 0;
	for (int i = 0; i < lanes.size(); i++) {
		Dictionary d = lanes[i];
		Lane l;
		l.pts = poly_of(d["pts"]);
		Variant ys = d.get("ys", Variant());
		if (ys.get_type() == Variant::PACKED_FLOAT32_ARRAY) { PackedFloat32Array a = ys; l.ys.assign(a.ptr(), a.ptr() + a.size()); }
		else if (ys.get_type() == Variant::ARRAY) { Array a = ys; for (int k = 0; k < a.size(); k++) l.ys.push_back((float)(double)a[k]); }
		l.closed = d.get("closed", false); l.cart = d.get("cart", false); l.apart = d.get("apart", false); l.pier = d.get("pier", false);
		l.only_ends = d.has("only_ends"); l.ground = d.has("ground"); l.both_ends = d.get("both_ends", false); l.steps = d.has("steps");
		l.has_ramp = d.has("ramp"); l.has_cut = d.has("cut"); l.has_led = d.has("led");
		if (l.has_ramp) l.ramp = bytes(d["ramp"]);
		if (l.has_cut) l.cut = bytes(d["cut"]);
		if (l.has_led) { Dictionary e = d["led"]; l.led_at = e["at"]; l.led_far = e["far"]; }
		if (d.has("shape")) { Poly s = poly_of(d["shape"]); ramped.push_back({ box_of(s, 0.0), s }); }
		n_all += (int)l.pts.size();
		if (!l.pier) pier0 = n_all;
		if (!l.apart) pier2 = n_all;
		L.push_back(l);
	}
	pier1 = n_all;
	for (int k = 0; k < piazzas.size(); k++) {
		Dictionary d = piazzas[k];
		Piazza z;
		z.at = d["at"];
		z.has_outline = d.has("outline"); z.has_rim = d.has("rim");
		if (z.has_rim) { PackedFloat32Array a = d["rim"]; z.rim.assign(a.ptr(), a.ptr() + a.size()); }
		z.edge_r = d.get("edge_r", 0.0); z.y = d.get("y", 0.0); z.level = d.get("level", o_level); z.far = d.get("far", true);
		Z.push_back(z);
	}
	join_lanes();
	for (int i : inner) pz[i] = -2;
	for (int i : tips) pz[i] = -3;
	open_grounds(piazzas);
	for (int k = 0; k < piazzas.size() && k < (int)G.size(); k++) {
		Dictionary shape = piazzas[k];
		Array ds = shape.get("doors", Array());
		for (int i = 0; i < ds.size(); i++) { Array d = ds[i]; doors.push_back({ d[0], d[1] }); }
		if (!G[k].gates.empty() && shape.has("by_gate")) { Poly q = poly_of(shape["by_gate"]); by_gate.insert(by_gate.end(), q.begin(), q.end()); }
	}
	nets();
	join_far();
	ready_to_ask();
	Dictionary out;
	PackedFloat32Array yy;
	yy.resize(y.size());
	std::copy(y.begin(), y.end(), yy.ptrw());
	PackedInt32Array nn, zz;
	nn.resize(net.size());
	std::copy(net.begin(), net.end(), nn.ptrw());
	zz.resize(pz.size());
	std::copy(pz.begin(), pz.end(), zz.ptrw());
	out["p"] = packed(p);
	out["y"] = yy;
	out["net"] = nn;
	out["pz"] = zz;
	PackedInt32Array in, ti;
	for (int i : inner) in.push_back(i);
	for (int i : tips) ti.push_back(i);
	out["inner"] = in;
	out["tips"] = ti;
	Array gs;
	for (const Ground &g : G) {
		Dictionary d;
		TypedArray<PackedVector2Array> raws, grown;
		for (const Poly &q : g.raws) raws.push_back(packed(q));
		for (const Poly &q : g.grown) grown.push_back(packed(q));
		PackedFloat32Array rads;
		for (float r : g.rads) rads.push_back(r);
		PackedInt32Array gates;
		for (int i : g.gates) gates.push_back(i);
		d["y"] = g.y; d["outline"] = packed(g.outline); d["convex"] = g.convex; d["raws"] = raws; d["grown"] = grown; d["mids"] = packed(g.mids); d["rads"] = rads;
		d["corners"] = packed(g.corners); d["before"] = packed(g.before); d["after"] = packed(g.after); d["first"] = g.first; d["gates"] = gates;
		d["spots"] = packed(g.spots); d["spot_first"] = g.spot_first;
		gs.push_back(d);
	}
	out["grounds"] = gs;
	return out;
}

Array RioWalk::links() const {
	Array out;
	out.resize(nb.size());
	for (size_t i = 0; i < nb.size(); i++) {
		PackedInt32Array a;
		PackedFloat32Array b, c;
		a.resize(nb[i].to.size()); b.resize(nb[i].to.size()); c.resize(nb[i].to.size());
		std::copy(nb[i].to.begin(), nb[i].to.end(), a.ptrw());
		std::copy(nb[i].e.begin(), nb[i].e.end(), b.ptrw());
		std::copy(nb[i].s.begin(), nb[i].s.end(), c.ptrw());
		out[i] = Array::make(a, b, c);
	}
	return out;
}

void RioWalk::shut_in(V2 at) const {
	std::lock_guard<std::mutex> g(shut_lock);
	if (std::find(shut_at.begin(), shut_at.end(), at) == shut_at.end()) shut_at.push_back(at);
}

// ---------------------------------------------------------------- open ground (open_ground.gd)

Poly RioWalk::grow(const Poly &q, double by) {
	TypedArray<PackedVector2Array> got = Geometry2D::get_singleton()->offset_polygon(packed(q), by, Geometry2D::JOIN_MITER);
	return got.is_empty() ? q : poly_of(got[0]);
}

void RioWalk::ground_of(Ground &g, const Dictionary &shape) const {
	g.y = shape.get("y", 0.0);
	if (shape.has("outline")) g.outline = poly_of(shape["outline"]);
	else {
		V2 at = shape["at"];
		PackedFloat32Array rim;
		if (shape.has("rim")) rim = shape["rim"];
		const int n = shape.has("rim") ? (int)rim.size() : 24;
		const double r = shape.get("edge_r", 0.0);
		for (int k = 0; k < n; k++) g.outline.push_back(at + mul(from_angle(TAUD * k / n), shape.has("rim") ? (double)rim[k] : r));
	}
	Poly &o = g.outline;
	for (size_t i = 0; o.size() > 3 && i < o.size(); i++) {      // the points that hardly bend it left out, not two running
		V2 a = o[(i + o.size() - 1) % o.size()], b = o[(i + 1) % o.size()];
		if (dist(closest(o[i], a, b), o[i]) < 0.12) o.erase(o.begin() + i);
	}
	if (o.size() < 3) return;
	Geometry2D *geo = Geometry2D::get_singleton();
	if (geo->is_polygon_clockwise(packed(o))) std::reverse(o.begin(), o.end());
	Array blocks = shape.get("blocks", Array());
	for (int b = 0; b < blocks.size(); b++) {
		Poly raw = poly_of(blocks[b]);
		if (raw.size() < 3) continue;
		Poly hull = poly_of(geo->convex_hull(packed(raw)));
		hull.pop_back();
		Poly big = grow(hull, o_clear);
		V2 c;
		for (V2 q : hull) c += q / (float)hull.size();
		double r = 0.0;
		for (V2 q : big) r = maxd(r, dist(q, c));
		g.raws.push_back(hull);
		g.grown.push_back(big);
		g.mids.push_back(c);
		g.rads.push_back((float)r);
	}
	for (const Poly &raw : g.raws) {
		Poly ring = grow(raw, o_clear + o_corner), tight = grow(raw, o_clear + 0.03);
		const size_t n = ring.size();
		for (size_t i = 0; i < n; i++)
			if (!turn(g, ring[i], ring[(i + n - 1) % n], ring[(i + 1) % n]) && tight.size() == n) turn(g, tight[i], tight[(i + n - 1) % n], tight[(i + 1) % n]);
	}
	const size_t n = o.size();
	for (size_t i = 0; i < n; i++) {
		V2 a = o[(i + n - 1) % n], q = o[i], b = o[(i + 1) % n], u = norm(q - a), v = norm(b - q);
		if (cross(u, v) < -0.06) {
			g.convex = false;
			V2 into = mul(norm(V2(-u.y, u.x) + V2(-v.y, v.x)), o_inset);
			turn(g, q + into, a + into, b + into);
		}
	}
}

bool RioWalk::turn(Ground &g, V2 at, V2 prev, V2 next) const {
	if (!in_poly(at, g.outline)) return false;
	if (!inside(g, at).empty()) return false;
	g.corners.push_back(at);
	g.before.push_back(prev);
	g.after.push_back(next);
	return true;
}

bool RioWalk::taut(const Ground &g, int i, V2 dir) {
	V2 c = g.corners[i];
	double a = cross(dir, g.before[i] - c) / maxd(0.01, (double)len(dir) * (double)dist(g.before[i], c));
	double b = cross(dir, g.after[i] - c) / maxd(0.01, (double)len(dir) * (double)dist(g.after[i], c));
	return a * b >= 0.0 || mind(std::fabs(a), std::fabs(b)) < 0.12;
}

V2 RioWalk::onto(const Ground &g, V2 q, double inset) const {
	if (has(g, q)) return q;
	V2 best = q;
	double bd = INFD;
	const size_t n = g.outline.size();
	for (size_t i = 0; i < n; i++) {
		V2 a = g.outline[i], b = g.outline[i + 1 == n ? 0 : i + 1], c = closest(q, a, b);
		double d = dist2(c, q);
		if (d < bd) {
			bd = d;
			best = c + mul(norm(V2(a.y - b.y, b.x - a.x)), inset);
		}
	}
	return best;
}

V2 RioWalk::from(const Ground &g, V2 at) const {
	V2 q = onto(g, at);
	return dist(q, at) <= o_beside + o_inset ? at : q;
}

std::vector<int> RioWalk::inside(const Ground &g, V2 q) {
	std::vector<int> out;
	for (size_t k = 0; k < g.grown.size(); k++)
		if (dist2(q, g.mids[k]) < (double)g.rads[k] * (double)g.rads[k] && in_poly(q, g.grown[k])) out.push_back((int)k);
	return out;
}

bool RioWalk::sees(const Ground &g, V2 a, V2 b, const std::vector<int> &ka, const std::vector<int> &kb) const {
	for (int k = 0; k < (int)g.raws.size(); k++) {
		V2 m = g.mids[k];
		if (dist2(closest(m, a, b), m) >= (double)g.rads[k] * (double)g.rads[k]) continue;
		const Poly *poly = &g.grown[k];
		const bool ia = hit(ka, k), ib = hit(kb, k);
		if (ia || ib) {
			if ((ia && in_poly(a, g.raws[k])) || (ib && in_poly(b, g.raws[k]))) continue;
			poly = &g.raws[k];
		}
		for (size_t i = 0; i < poly->size(); i++)
			if (crosses(a, b, (*poly)[i ? i - 1 : poly->size() - 1], (*poly)[i], nullptr)) return false;
	}
	if (!g.convex) {
		const int steps = (int)(dist(a, b) / 0.7);
		for (int s = 1; s < steps; s++) {
			V2 q = lerp2(a, b, (double)s / steps);
			if (!in_poly(q, g.outline) && mind(dist(q, a), dist(q, b)) > o_beside * 1.5) return false;
		}
	}
	return true;
}

// ---------------------------------------------------------------- the ways on (households.gd _hooks_work)

void RioWalk::ready_to_ask() {
	const double cell = max_off + 0.5;
	for (int i = 0; i < (int)p.size(); i++) cells[sq((int64_t)floor(p[i].x / cell), (int64_t)floor(p[i].y / cell))].push_back(i);
	const int n = (int)p.size();
	two_a.assign(n, -1); two_b.assign(n, -1);
	two_ea.assign(n, 0); two_eb.assign(n, 0); two_sa.assign(n, 0); two_sb.assign(n, 0);
	for (int i = 0; i < n; i++) {
		const Next &N = nb[i];
		if (N.to.size() == 2 && N.to[0] != N.to[1] && N.to[0] != i && N.to[1] != i) {
			two_a[i] = N.to[0]; two_b[i] = N.to[1]; two_ea[i] = N.e[0]; two_eb[i] = N.e[1]; two_sa[i] = N.s[0]; two_sb[i] = N.s[1];
		}
		nfrom.push_back((int)nto.size());
		nto.insert(nto.end(), N.to.begin(), N.to.end());
		neff.insert(neff.end(), N.e.begin(), N.e.end());
		nslope.insert(nslope.end(), N.s.begin(), N.s.end());
	}
	nfrom.push_back((int)nto.size());
}

std::vector<int> RioWalk::points_near(V2 at, double most) const {
	const double cell = most + 0.5;
	std::vector<int> out;
	const int64_t mx = (int64_t)floor(at.x / cell), mz = (int64_t)floor(at.y / cell);
	for (int dx = -1; dx <= 1; dx++)
		for (int dz = -1; dz <= 1; dz++) {
			auto c = cells.find(sq(mx + dx, mz + dz));
			if (c != cells.end()) out.insert(out.end(), c->second.begin(), c->second.end());
		}
	std::sort(out.begin(), out.end());
	return out;
}

V2 RioWalk::door_of(V2 at) const {
	for (auto &d : doors) if (d.first == at) return d.second;
	return at;
}

bool RioWalk::steps_on(V2 at, double h, int k) const {
	const Ground &g = G[k];
	if (g.outline.size() < 3) return false;
	if (has(g, at)) return true;
	V2 q = onto(g, at);
	return std::fabs(h - g.y) <= o_level && sees(g, at, q, inside(g, at), inside(g, q));
}

void RioWalk::open_hooks(V2 at, double h, int k, std::vector<Hook> &out, double off) const {
	const Ground &g = G[k];
	if (g.outline.size() < 3) return;
	const std::vector<int> none;
	const V2 f = from(g, at);
	const std::vector<int> ka = inside(g, f);
	const double up = std::fabs(h - g.y) * climb + dist(f, at) * off;
	const size_t n = out.size();
	for (size_t i = 0; i < g.corners.size(); i++)
		if (taut(g, (int)i, f - g.corners[i]) && sees(g, f, g.corners[i], ka, none)) out.push_back({ g.first + (int)i, up + dist(f, g.corners[i]) });
	auto by_gate = [&](int a) { return std::fabs(h - (double)y[a]) * climb + dist(f, at) * off + dist(f, p[a]); };
	for (int a : g.gates) {
		V2 q = onto(g, p[a]);
		if (sees(g, f, q, ka, inside(g, q))) out.push_back({ a, by_gate(a) });
	}
	if (out.size() == n && g.corners.size() + g.gates.size() > 0) {
		shut_in(at);
		for (size_t i = 0; i < g.corners.size(); i++) out.push_back({ g.first + (int)i, up + dist(f, g.corners[i]) });
		for (int a : g.gates) out.push_back({ a, by_gate(a) });
	}
	for (size_t s = 0; s < g.spots.size(); s++) {
		if (dist(g.spots[s], at) < 0.05) out.push_back({ g.spot_first + (int)s, 0.0 });
		else if (sees(g, f, g.spots[s], ka, inside(g, g.spots[s]))) out.push_back({ g.spot_first + (int)s, up + dist(f, g.spots[s]) });
	}
}

std::vector<Hook> RioWalk::work(V2 at, double h) const {
	std::vector<char> mine(Z.size(), 0);
	bool any_mine = false;
	for (int k = 0; k < (int)Z.size(); k++) if (on_piazza(at, k)) mine[k] = 1;
	std::vector<Hook> open;
	const bool walk = !G.empty();
	if (walk)
		for (int k = 0; k < (int)Z.size(); k++) {
			if (!mine[k]) continue;
			if (!steps_on(at, h, k)) { mine[k] = 0; continue; }
			open_hooks(at, h, k, open, 1.0);
		}
	for (char m : mine) any_mine = any_mine || m;
	struct Way { int net; Hook h; };
	std::vector<Way> best, past;                      // in the order they were found, as GDScript's dictionaries keep them
	auto of = [](std::vector<Way> &l, int n) -> Way * {
		for (Way &w : l) if (w.net == n) return &w;
		return nullptr;
	};
	auto drop = [](std::vector<Way> &l, int n) {
		for (size_t i = 0; i < l.size(); i++) if (l[i].net == n) { l.erase(l.begin() + i); return; }
	};
	auto put = [&](std::vector<Way> &l, int n, const Hook &v) {
		Way *w = of(l, n);
		if (w) w->h = v;
		else l.push_back({ n, v });
	};
	auto keys = [](const std::vector<Way> &l) {
		std::vector<int> out;
		for (const Way &w : l) out.push_back(w.net);
		return out;
	};
	for (int i : points_near(at, max_off)) {
		const double away_ = dist(at, p[i]);
		if (away_ > max_off) continue;
		const int k = pz[i];
		if ((k >= 0 && walk) || k == -2 || (k == -3 && std::fabs(h - (double)y[i]) > tip)) continue;
		const double e = away_ * (k >= 0 && mine[k] ? 1.0 : off_lane) + std::fabs(h - (double)y[i]) * climb;
		int n = net[i];
		if (i >= pier0 && i < pier1) n = -1 - n;
		Way *b = of(best, n);
		if (!b || e < b->h.e) {
			if (!ramped.empty() && through_ramp(at, p[i])) {
				Way *q = of(past, n);
				if (!q || e < q->h.e) put(past, n, { i, e });
				continue;
			}
			put(best, n, { i, e });
		}
	}
	for (const Way &w : past) if (!of(best, w.net)) best.push_back(w);
	if (walk)
		for (int k = 0; k < (int)G.size(); k++) {
			const Ground &g = G[k];
			if (mine[k] || g.outline.size() < 3 || g.gates.size() + g.corners.size() == 0) continue;
			const double d = away(g, at);
			const int n = net[!g.gates.empty() ? g.gates[0] : g.first];
			const double e = d * off_lane + std::fabs(h - g.y) * climb;
			if (d > max_off) continue;
			Way *b = of(best, n);
			if ((!b || e < b->h.e) && (steps_on(at, h, k) || (open.empty() && !b))) {
				drop(best, n);
				open_hooks(at, h, k, open, off_lane);
			}
		}
	if (walk && any_mine && !tips.empty())
		for (int n : keys(best)) {
			if (n < 0 || !(std::fabs(h - (double)y[of(best, n)->h.i]) > tip)) continue;
			bool ways = false;
			for (int k = 0; k < (int)G.size() && !ways; k++)
				if (mine[k]) for (int a : G[k].gates) if (pz[a] == -3 && net[a] == n) { ways = true; break; }
			if (ways) drop(best, n);
		}
	if (dry_on) {
		std::vector<Hook> some;                          // _dry_open
		bool paved = false, asked = false;
		for (const Hook &o : open) {
			bool ok = dist(at, p[o.i]) < 0.05;
			if (!ok) {
				if (!asked) {
					asked = true;
					for (const Ground &g : G) paved = paved || (g.outline.size() > 2 && has(g, at));
				}
				ok = paved || W->dry(at, p[o.i]);
			}
			if (ok) some.push_back(o);
		}
		if (!some.empty()) open = some;
		for (int n : keys(best)) {
			const Hook &b = of(best, n)->h;
			if (n < 0 && dist(at, p[b.i]) < 3.0 && std::fabs(W->deck_at(at) - (double)y[b.i]) < 0.1 && net_first_of(b.i) < pier0 && W->dry(at, p[b.i])) return { b };
		}
		for (int n : keys(best))
			if (n < 0 && any_mine)
				for (const Hook &o : open) if (net[o.i] == -1 - n) { drop(best, n); break; }
		for (int n : keys(best)) {
			Way *b = of(best, n);
			const V2 q = p[b->h.i];
			if (!W->dry(at, q)) b->h = dry_hook(at, h, b->h, n, max_off, off_lane, mine, true);
			else if (n < 0 && !W->clear(at, q)) {
				bool own_lanes = !open.empty();
				for (const Way &w : best) own_lanes = own_lanes || (w.net >= 0 && !w.h.wet);
				if (own_lanes) { drop(best, n); continue; }
				b->h = dry_hook(at, h, b->h, n, max_off, off_lane, mine, false);
			} else if (n < 0) {
				b->h.five = true;
				b->h.wet = false;
				b->h.pre.clear();
				b->h.slope = W->steepest({ at, q });
			}
			if (n < 0 && b->h.wet) drop(best, n);
		}
		if (open.empty() && best.size() > 1) {
			bool other = false;
			for (const Way &w : best) other = other || !w.h.wet;
			if (other) for (int n : keys(best)) if (of(best, n)->h.wet) drop(best, n);
		}
	}
	std::vector<Hook> out;
	if (!open.empty() && std::find(by_gate.begin(), by_gate.end(), at) != by_gate.end()) best.clear();
	for (const Way &w : best) out.push_back(w.h);
	out.insert(out.end(), open.begin(), open.end());
	return out;
}

Hook RioWalk::dry_hook(V2 at, double h, const Hook &was, int n, double most, double off, const std::vector<char> &mine, bool go_round) const {
	const V2 from_ = W->beside(at);
	Poly pre;
	if (from_ != at) pre.push_back(from_);
	const double more = dist(from_, at) * off;
	std::vector<std::pair<double, int>> list;
	for (int i : points_near(from_, most)) {
		if (net[i] != (n >= 0 ? n : -1 - n) || (n < 0) != (i >= pier0 && i < pier1) || (pz[i] >= 0 && !G.empty()) || pz[i] == -2 || (pz[i] == -3 && std::fabs(h - (double)y[i]) > tip) || dist(from_, p[i]) > most) continue;
		list.push_back({ more + dist(from_, p[i]) * (pz[i] >= 0 && mine[pz[i]] ? 1.0 : off) + std::fabs(h - (double)y[i]) * climb, i });
	}
	std::sort(list.begin(), list.end());
	bool found = false, through = false;
	Hook best{ 0, 0 }, thr{ 0, 0 };
	for (auto &e : list) {
		const bool free = W->clear(from_, p[e.second]);
		if ((free || !through) && W->dry(from_, p[e.second])) {
			if (free) {
				found = true;
				best = { e.second, e.first, true, false, pre };
				break;
			}
			through = true;
			thr = { e.second, e.first, true, false, pre };
		}
	}
	int tries = 0;
	if (go_round)
		for (auto &e : list) {
			if (e.second >= pier2 && e.second < pier1) continue;
			if (tries >= (found ? 3 : tries_most) || (found && e.first >= best.e)) break;
			tries++;
			Found r = W->round(from_, h, p[e.second], y[e.second]);
			if (r.ok && (!found || more + r.effort < best.e)) {
				found = true;
				best = { e.second, more + r.effort, true, false, pre };
				if (r.pts.size() > 2) best.pre.insert(best.pre.end(), r.pts.begin() + 1, r.pts.end() - 1);
			}
		}
	if (!found && through && n >= 0) { thr.slope = INFD; return thr; }
	if (!found) return { was.i, was.e, true, true, {}, INFD };
	Poly way = { from_ };
	way.insert(way.end(), best.pre.begin(), best.pre.end());
	way.push_back(p[best.i]);
	double slope = W->steepest(way);
	if (n >= 0) {
		double had = INFD;
		for (float s : nb[was.i].s) had = mind(had, maxd(0.0, s));
		slope = maxd(slope, had);
	}
	best.slope = slope;
	return best;
}

std::vector<Hook> RioWalk::own(const std::vector<Hook> &hks, V2 at) const {
	if (G.empty()) return hks;
	std::vector<Hook> out;
	for (const Hook &h : hks) {
		const int k = pz[h.i];
		if (k < 0 || h.i < G[k].spot_first || dist(p[h.i], at) < 0.05) out.push_back(h);
	}
	return out;
}

// ---------------------------------------------------------------- the search (households.gd spread)

RioWalk::Tree RioWalk::search(const std::vector<Hook> &from_, double max_grade) const {
	Tree T;
	T.dist.assign(p.size(), INFD);
	T.prev.assign(p.size(), -1);
	double *D = T.dist.data();
	int *P = T.prev.data();
	struct It { double e; int p; };
	std::vector<It> h;
	h.reserve(256);
	for (const Hook &a : from_) {
		if (!(a.i >= 0 && a.e < D[a.i] && (max_grade < 0.0 || !a.five || a.slope <= max_grade + 0.0001))) continue;
		D[a.i] = a.e;
		h.push_back({ a.e, a.i });
		int q = (int)h.size() - 1;
		while (q > 0) {
			int up = (q - 1) >> 1;
			if (h[up].e <= h[q].e) break;
			std::swap(h[up], h[q]);
			q = up;
		}
	}
	int n = (int)h.size();
	const bool cart = max_grade >= 0.0;
	const double limit = max_grade + 0.0001;
	while (n > 0) {
		const double top = h[0].e;
		const int i = h[0].p;
		n--;
		if (n > 0) {
			const It l = h[n];
			int m = 0;
			while (true) {
				int c = m * 2 + 1;
				if (c >= n) break;
				if (c + 1 < n && h[c + 1].e < h[c].e) c++;
				if (h[c].e >= l.e) break;
				h[m] = h[c];
				m = c;
			}
			h[m] = l;
		}
		h.resize(n);
		if (top > D[i]) continue;
		for (int k = nfrom[i]; k < nfrom[i + 1]; k++) {
			int to = nto[k];
			double d = top + neff[k];
			if (!(d < D[to])) continue;
			if (cart && nslope[k] > limit) continue;
			D[to] = d;
			P[to] = i;
			int was = i;
			bool on = true;
			while (two_a[to] >= 0) {
				int nx = two_a[to];
				double nd;
				if (nx != was) {
					nd = d + two_ea[to];
					if (cart && two_sa[to] > limit) { on = false; break; }
				} else {
					nx = two_b[to];
					nd = d + two_eb[to];
					if (cart && two_sb[to] > limit) { on = false; break; }
				}
				if (nd >= D[nx]) { on = false; break; }
				D[nx] = nd;
				P[nx] = to;
				was = to;
				to = nx;
				d = nd;
			}
			if (!on) continue;
			h.push_back({ d, to });
			int q = n;
			n++;
			while (q > 0) {
				int up = (q - 1) >> 1;
				if (h[up].e <= d) break;
				h[q] = h[up];
				q = up;
			}
			h[q] = { d, to };
		}
	}
	return T;
}

// ---------------------------------------------------------------- what the scripts ask

Array RioWalk::given(const std::vector<Hook> &h) {
	Array out;
	out.resize(h.size());
	for (size_t i = 0; i < h.size(); i++) out[i] = h[i].five ? Array::make(h[i].i, h[i].e, h[i].wet, packed(h[i].pre), h[i].slope) : Array::make(h[i].i, h[i].e);
	return out;
}
Array RioWalk::given(const Tree &t) {
	PackedFloat64Array d;
	d.resize(t.dist.size());
	std::copy(t.dist.begin(), t.dist.end(), d.ptrw());
	PackedInt32Array q;
	q.resize(t.prev.size());
	std::copy(t.prev.begin(), t.prev.end(), q.ptrw());
	return Array::make(d, q);
}

Array RioWalk::hooks(Vector2 at, double h) const { return given(work(at, h)); }

Array RioWalk::spread(const Array &from_, double max_grade) const {
	std::vector<Hook> f;
	for (int i = 0; i < from_.size(); i++) {
		Array a = from_[i];
		Hook h{ (int)a[0], (double)a[1] };
		h.five = a.size() >= 5;
		if (h.five) h.slope = a[4];
		f.push_back(h);
	}
	return given(search(f, max_grade));
}

// Every question asked of the last map, asked of this one (households.gd _ask_ahead): [the ways on, the maps, the trees, [other doors, their ways on]]
Array RioWalk::ask_ahead(const Array &asked_h, const Array &asked_m, const Array &asked_t) const {
	std::map<std::tuple<float, float, double>, std::vector<Hook>> known;
	Array hs, ms, ts, more_k, more_h;
	auto ask = [&](V2 at, double h, bool told) -> const std::vector<Hook> & {
		if (!told) at = door_of(at);
		auto key = std::make_tuple(at.x, at.y, h);
		auto k = known.find(key);
		if (k != known.end()) return k->second;
		std::vector<Hook> &v = known[key] = work(at, h);
		if (!told) { more_k.push_back(Array::make(at, h)); more_h.push_back(given(v)); }
		return v;
	};
	for (int i = 0; i < asked_h.size(); i++) { Array k = asked_h[i]; hs.push_back(given(ask(k[0], k[1], true))); }
	for (int i = 0; i < asked_m.size(); i++) {
		Array k = asked_m[i];
		std::vector<Hook> f;
		for (int j = 1; j < k.size(); j += 2) {
			std::vector<Hook> o = own(ask(k[j], k[j + 1], false), k[j]);
			f.insert(f.end(), o.begin(), o.end());
		}
		ms.push_back(given(search(f, k[0]))[0]);
	}
	for (int i = 0; i < asked_t.size(); i++) { Array k = asked_t[i]; ts.push_back(given(search(ask(k[0], k[1], false), k[2]))); }
	return Array::make(hs, ms, ts, more_k, more_h);
}

void RioWalk::_bind_methods() {
	ClassDB::bind_method(D_METHOD("build", "world", "lanes", "piazzas", "numbers", "dry_feet"), &RioWalk::build);
	ClassDB::bind_method(D_METHOD("hooks", "at", "y"), &RioWalk::hooks);
	ClassDB::bind_method(D_METHOD("spread", "from", "max_grade"), &RioWalk::spread);
	ClassDB::bind_method(D_METHOD("ask_ahead", "asked_h", "asked_m", "asked_t"), &RioWalk::ask_ahead);
	ClassDB::bind_method(D_METHOD("links"), &RioWalk::links);
	ClassDB::bind_method(D_METHOD("shut"), &RioWalk::shut);
}
