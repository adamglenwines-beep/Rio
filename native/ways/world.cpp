#include "world.h"
#include <algorithm>
#include <godot_cpp/classes/geometry2d.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/vector4.hpp>
using namespace godot;

Poly poly_of(const Variant &v) {
	PackedVector2Array p = v.get_type() == Variant::ARRAY ? PackedVector2Array(Array(v)) : PackedVector2Array(v);
	return Poly(p.ptr(), p.ptr() + p.size());
}
PackedVector2Array packed(const Poly &p) {
	PackedVector2Array out;
	out.resize(p.size());
	std::copy(p.begin(), p.end(), out.ptrw());
	return out;
}
R2 box_of(const Poly &p, double by) {
	R2 b(p[0], V2());
	for (V2 q : p) b = b.expand(q);
	return b.grow((float)by);
}

void RioWorld::set_numbers(const Dictionary &d) {
	deepest = d["deepest"]; beside_m = d["beside"]; keep = d["keep"]; climb = d["climb"]; cart_span = d["cart_span"];
	walk_width = d["walk_width"]; head_width = d["head_width"]; deck_up = d["deck_up"]; max_grade = d["max_grade"];
	r_cell = d["cell"]; r_metre = d["metre"]; r_step = d["step"]; r_steep = d["steep"]; r_beyond = d["beyond"]; r_wade = d["wade"];
	r_most = (int)(double)d["most"]; r_tries = (int)(double)d["tries"];
	H = d["H"]; LEAN = d["LEAN"];
	hill = d["hill"]; island = d["island"];
}

void RioWorld::set_isles(const Array &list, const Dictionary &d) {
	isles.clear();
	for (int i = 0; i < list.size(); i++) {
		Dictionary s = list[i];
		Isle I;
		I.at = s["at"];
		I.half = s["half"];
		I.cell = s["cell"];
		I.n = s["n"];
		I.h_ = s["h"]; I.tw_ = s["tw"]; I.sd_ = s["sd"];
		isles.push_back(I);
	}
	for (Isle &I : isles) { I.h = I.h_.ptr(); I.tw = I.tw_.ptr(); I.sd = I.sd_.ptr(); }
	sea_depth = d["sea_depth"]; terrace_step = d["terrace_step"]; wall_from = d["wall_from"];
}

void RioWorld::set_terraces(const Dictionary &c, Rect2 box, bool some) {
	cells.clear();
	raised = some;
	raised_box = box;
	Array ids = c.keys();
	for (int i = 0; i < ids.size(); i++) {
		Dictionary grid = c[ids[i]];
		auto &out = cells[(int)ids[i]];
		Array ks = grid.keys();
		for (int k = 0; k < ks.size(); k++) {
			Array bands = grid[ks[k]];
			auto &b = out[(int64_t)ks[k]];
			for (int j = 0; j < bands.size(); j++) {
				Array one = bands[j];
				Vector4 w = one[1];
				b.push_back({ (double)one[0], { w.x, w.y, w.z, w.w } });
			}
		}
	}
}

void RioWorld::set_pads(const Array &p, const Array &s) {
	near.clear();
	for (int l = 0; l < 2; l++) {
		const Array &from = l ? s : p;
		auto &to = l ? stands : pads;
		to.clear();
		for (int i = 0; i < from.size(); i++) {
			Dictionary d = from[i];
			Pad P;
			P.at = d["at"]; P.r = d["r"]; P.y = d["y"];
			P.shaped = d.has("poly");
			if (P.shaped) P.poly = poly_of(d["poly"]);
			double r = P.r + 0.5;
			for (int64_t ix = (int64_t)floor((P.at.x - r) / 32.0); ix <= (int64_t)floor((P.at.x + r) / 32.0); ix++)
				for (int64_t iz = (int64_t)floor((P.at.y - r) / 32.0); iz <= (int64_t)floor((P.at.y + r) / 32.0); iz++) near.insert(sq(ix, iz));
			to.push_back(P);
		}
	}
}

void RioWorld::set_shore(const Array &d, const Array &s, const Array &l, const PackedVector2Array &j, const Array &q) {
	decks.clear(); sides.clear(); lines.clear(); quays.clear();
	rounds.clear();
	for (int i = 0; i < d.size(); i++) { Array a = d[i]; decks.push_back({ (Rect2)a[0], poly_of(a[1]) }); }
	for (int i = 0; i < l.size(); i++) {
		Dictionary L = l[i];
		lines.push_back({ (Vector2)L["at"], (Vector2)L["dir"], (double)L["len"], (double)L["walk"], (double)L.get("walk_w", walk_width), (double)L.get("head_w", head_width) });
	}
	for (int i = 0; i < s.size(); i++) {
		Array a = s[i];
		DeckSide S;
		S.box = a[0];
		Array e = a[1];
		for (int k = 0; k < e.size(); k++) { Array x = e[k]; S.edges.push_back({ (Vector2)x[0], (Vector2)x[1] }); }
		Dictionary L = a[2];
		S.line = -1;                                   // a dockhouse: nobody goes over any side of it
		for (int k = 0; k < l.size() && !L.is_empty() && S.line < 0; k++) if (Variant(l[k]) == a[2]) S.line = k;
		sides.push_back(S);
	}
	joints.assign(j.ptr(), j.ptr() + j.size());
	for (int i = 0; i < q.size(); i++) quays.push_back(poly_of(q[i]));
}

void RioWorld::set_solid(const Array &s) {
	solid.clear();
	rounds.clear();
	for (int i = 0; i < s.size(); i++) { Array a = s[i]; solid.push_back({ (Rect2)a[0], poly_of(a[1]) }); }
}

// ---------------------------------------------------------------- the ground (island.gd, terraces.gd, levelling.gd)

int RioWorld::which(double x, double z) const {
	if (std::fabs(x) < isles[0].half && std::fabs(z) < isles[0].half) return 0;
	for (size_t i = 1; i < isles.size(); i++) {
		const Isle &s = isles[i];
		if (std::fabs(x - s.at.x) < s.half && std::fabs(z - s.at.y) < s.half) return (int)i;
	}
	return -1;
}

double RioWorld::grid(const float *a, double x, double z, double outside) const {
	const Isle &I = isles[0];
	const int64_t n = I.n;
	double fx = (x + I.half) / I.cell, fz = (z + I.half) / I.cell;
	if (fx < 0.0 || fz < 0.0 || fx >= n - 1 || fz >= n - 1) return outside;
	int64_t ix = (int64_t)fx, iz = (int64_t)fz, k = iz * n + ix;
	double tx = fx - ix, tz = fz - iz;
	return lerpd(lerpd(a[k], a[k + 1], tx), lerpd(a[k + n], a[k + n + 1], tx), tz);
}

double RioWorld::grid_of(const Isle &s, const float *a, double x, double z) {
	const int64_t m = s.n;
	double fx = (x - s.at.x + s.half) / s.cell, fz = (z - s.at.y + s.half) / s.cell;
	int64_t ix = std::min(std::max((int64_t)fx, (int64_t)0), m - 2), iz = std::min(std::max((int64_t)fz, (int64_t)0), m - 2), k = iz * m + ix;
	double tx = clampd(fx - ix, 0.0, 1.0), tz = clampd(fz - iz, 0.0, 1.0);
	return lerpd(lerpd(a[k], a[k + 1], tx), lerpd(a[k + m], a[k + m + 1], tx), tz);
}

double RioWorld::coast(double x, double z) const {
	if (isles.size() > 1 && (std::fabs(x) >= isles[0].half || std::fabs(z) >= isles[0].half)) {
		int i = which(x, z);
		if (i > 0) return grid_of(isles[i], isles[i].sd, x, z);
	}
	return grid(isles[0].sd, x, z, -1000.0);
}

double RioWorld::raised_at(double x, double z) const {
	if (!raised_box.has_point(V2((float)x, (float)z))) return NAN;
	int i = which(x, z);
	auto g = cells.find(i);
	if (g == cells.end() || i < 0) return NAN;
	const Isle &s = isles[i];
	double fx = x - s.at.x + s.half, fz = z - s.at.y + s.half;
	int64_t k = (int64_t)fz * s.n + (int64_t)fx;
	auto b = g->second.find(k);
	if (b == g->second.end()) return NAN;
	double u = fx - (int64_t)fx, v = fz - (int64_t)fz;
	double a = s.h[k], c = s.h[k + s.n + 1], y;
	if (u >= v) { double q = s.h[k + 1]; y = a + u * (q - a) + v * (c - q); }
	else { double q = s.h[k + s.n]; y = a + v * (q - a) + u * (c - q); }
	for (const Band &B : b->second)
		if (y > B.E && y < B.E + H) {
			double q0 = B.w[0], q1 = B.w[1], q2 = B.w[2], q3 = B.w[3];
			double w = u >= v ? q0 + u * (q1 - q0) + v * (q2 - q1) : q0 + v * (q3 - q0) + u * (q2 - q3);
			if (!(w > 0.0)) return NAN;
			return lerpd(y, B.E + H * mind(1.0, (y - B.E) / LEAN), w);
		}
	return NAN;
}

double RioWorld::bare(double x, double z) const {
	float px, py;
	int i = -1;
	if (isles.size() > 1 && (std::fabs(x) >= isles[0].half || std::fabs(z) >= isles[0].half)) i = which(x, z);
	if (i > 0) { px = (float)grid_of(isles[i], isles[i].h, x, z); py = (float)grid_of(isles[i], isles[i].tw, x, z); }
	else { px = (float)grid(isles[0].h, x, z, -sea_depth); py = (float)grid(isles[0].tw, x, z, 0.0); }
	double h0 = px, tw = py;
	if (tw <= 0.0) return h0;
	double k = h0 / terrace_step;
	return lerpd(h0, (floor(k) + clampd((k - floor(k) - wall_from) / (1.0 - wall_from), 0.0, 1.0)) * terrace_step, tw);
}

double RioWorld::valley(double x, double z) const {
	if (raised) {
		double up = raised_at(x, z);
		if (!std::isnan(up)) return up;
	}
	return bare(x, z);
}

double RioWorld::level(double x, double z, double g) const {
	if (near.find(sq((int64_t)floor(x / 32.0), (int64_t)floor(z / 32.0))) == near.end()) return g;
	V2 p((float)x, (float)z);
	for (const Pad &P : pads) {
		double dx = x - P.at.x, dz = z - P.at.y;
		if (dx * dx + dz * dz <= P.r * P.r && (!P.shaped || in_poly(p, P.poly))) return P.y;
	}
	for (const Pad &P : stands)
		if (dist2(P.at, p) <= P.r * P.r && in_poly(p, P.poly)) return P.y;
	return g;
}

double RioWorld::height(double x, double z) const {
	double g = valley(x, z);
	return pads.empty() ? g : level(x, z, g);
}

// ---------------------------------------------------------------- dry feet (foot_ways.gd)

bool RioWorld::on_deck(V2 p) const {
	for (const Shape &D : decks) if (D.box.has_point(p) && in_poly(p, D.poly)) return true;
	return false;
}

double RioWorld::depth(V2 p) const {
	double d = -valley(p.x, p.y);
	return d <= 0.0 || on_deck(p) ? 0.0 : d;
}

double RioWorld::deck_y(const Line &L, V2 p) const {
	V2 o = p - L.at;
	double out = dot(o, L.dir), side = fabsf(dot(o, orth(L.dir)));
	bool on = out < L.walk ? side <= walk_width * 0.5 + 0.1 : side <= head_width * 0.5 + 0.1;
	if (out < 0.0) on = out > -1.5 && side < 1.7;
	return on && out <= L.len + 0.1 ? deck_up + 0.05 : -INFD;
}

double RioWorld::deck_at(V2 p) const {
	double y = -INFD;
	for (const Line &L : lines) if (dist2(L.at, p) < pow(L.len + 4.0, 2.0)) y = maxd(y, deck_y(L, p));
	return y;
}

double RioWorld::line_dist(const Line &L, V2 q) const {
	V2 p(-L.dir.y, L.dir.x);
	double along = dot(q - L.at, L.dir), side = fabsf(dot(q - L.at, p)), best = INFD;
	const double part[2][3] = { { 0.0, L.walk, L.walk_w * 0.5 }, { L.walk, L.len, L.head_w * 0.5 } };
	for (auto &t : part) {
		double dx = maxd(0.0, maxd(t[0] - along, along - t[1])), dz = maxd(0.0, side - t[2]);
		best = mind(best, len(V2((float)dx, (float)dz)));
	}
	return best;
}

bool RioWorld::near_side(const R2 &box) const {
	for (const DeckSide &S : sides) if (S.box.intersects(box)) return true;
	return false;
}

bool RioWorld::over_side(V2 a, V2 b) const {
	R2 box = R2(a, V2()).expand(b).grow((float)0.05);
	for (const DeckSide &S : sides) {
		if (!S.box.intersects(box)) continue;
		for (auto &e : S.edges) {
			V2 x;
			if (!crosses(a, b, e.first, e.second, &x)) continue;
			if (S.line >= 0) {
				const Line &L = lines[S.line];
				if (dot(x - L.at, L.dir) < 0.3) continue;
				bool other = false;
				for (size_t o = 0; o < lines.size() && !other; o++) {
					const Line &O = lines[o];
					if (O.at == L.at && O.dir == L.dir && O.len == L.len && O.walk == L.walk) continue;
					other = line_dist(O, x) < 0.3;
				}
				if (other) continue;
				bool paved = false;
				for (const Poly &q : quays) {
					double d = INFD;
					for (size_t i = 0; i < q.size(); i++) d = mind(d, dist(x, closest(x, q[i], q[(i + 1) % q.size()])));
					if (maxd(0.0, in_poly(x, q) ? -d : d) < 0.3) { paved = true; break; }
				}
				for (size_t j = 0; j < joints.size() && !paved; j++) paved = dist(joints[j], x) < 0.6;
				if (paved) continue;
			}
			return true;
		}
	}
	return false;
}

bool RioWorld::dry(V2 a, V2 b) const {
	if (!island) return true;
	V2 mid = mul(a + b, 0.5);
	double half = dist(a, b) * 0.5;
	if (coast(mid.x, mid.y) > half + 6.0) return true;
	if (near_side(R2(a, V2()).expand(b).grow((float)(beside_m + 0.05)))) {
		V2 side = mul(orth(norm(b - a)), beside_m);
		if (over_side(a, b) || over_side(a + side, b + side) || over_side(a - side, b - side)) return false;
	}
	int n = std::max(1, (int)ceil(half * 2.0 / 0.8));
	for (int k = 0; k <= n; k++) {
		V2 p = lerp2(a, b, (double)k / n);
		if (valley(p.x, p.y) < -deepest && !on_deck(p)) return false;
	}
	return true;
}

bool RioWorld::next_dry(V2 a, double ya, V2 b, double yb) const {
	if (ya > 0.0 && yb > 0.0 && !near_side(R2(a, V2()).expand(b).grow((float)(beside_m + 0.05)))) return true;
	return dry(a, b);
}

std::vector<const Shape *> RioWorld::walls_in(const R2 &box, V2 a, V2 b) const {
	std::vector<const Shape *> out;
	for (const Shape &S : solid) if (S.box.intersects(box) && !in_poly(a, S.poly) && !in_poly(b, S.poly)) out.push_back(&S);
	return out;
}

bool RioWorld::in_walls(V2 p, const std::vector<const Shape *> &walls, double keep) {
	for (const Shape *S : walls)
		if (S->box.has_point(p)) {
			if (in_poly(p, S->poly)) return true;
			for (size_t i = 0; i < S->poly.size(); i++)
				if (dist2(closest(p, S->poly[i ? i - 1 : S->poly.size() - 1], S->poly[i]), p) < keep * keep) return true;
		}
	return false;
}

bool RioWorld::clear(V2 a, V2 b) const {
	R2 box = R2(a, V2()).expand(b);
	for (const Shape &S : solid)
		if (S.box.intersects(box) && !in_poly(a, S.poly) && !in_poly(b, S.poly) &&
				!Geometry2D::get_singleton()->intersect_polyline_with_polygon(packed({ a, b }), packed(S.poly)).is_empty()) return false;
	return true;
}

V2 RioWorld::beside(V2 p) const {
	if (!island || depth(p) <= deepest) return p;
	for (double r = 0.5; r <= r_wade; r += 0.5) {
		int n = (int)ceil(TAUD * r / 0.8);
		for (int k = 0; k < n; k++) {
			V2 q = p + mul(from_angle(TAUD * k / n), r);
			if (depth(q) <= deepest - 0.05 && !in_walls(q, walls_in(R2(q, V2()).grow((float)0.1), p, p), keep)) return q;
		}
	}
	return p;
}

double RioWorld::steepest(const Poly &way) const {
	std::vector<float> ys;
	auto at = [&](V2 q) { ys.push_back((float)maxd(maxd(0.0, height(q.x, q.y)), deck_at(q))); };
	for (size_t i = 0; i < way.size(); i++) {
		if (i > 0) {
			int n = std::max(1, (int)ceil((double)dist(way[i], way[i - 1])));
			for (int k = 1; k < n; k++) at(lerp2(way[i - 1], way[i], (double)k / n));
		}
		at(way[i]);
	}
	double most = 0.0;
	int span = (int)cart_span;
	for (int i = 0; i < (int)ys.size(); i++) {
		int j = std::min(i + span, (int)ys.size() - 1);
		if (j > i) most = maxd(most, std::fabs((double)ys[j] - (double)ys[i]) / span);
	}
	return most;
}

// ---------------------------------------------------------------- the way round, over open ground

Found RioWorld::over_ground(V2 a, V2 goal, double goal_y, double far, const std::vector<const Shape *> &walls, int most) const {
	Found none;
	if (depth(a) > deepest || depth(goal) > deepest) return none;
	const double cell = r_cell, metre = r_metre;
	R2 box = R2(a, V2()).expand(goal).grow((float)r_beyond);
	V2 g_at = goal - a;
	const int gx = (int)roundf(g_at.x / (float)cell), gy = (int)roundf(g_at.y / (float)cell);
	struct Sq { double y = NAN, d = INFD; int fx = 0, fy = 0; bool done = false; };
	std::unordered_map<int64_t, Sq> S;
	S.reserve(4096);
	auto spot = [&](int x, int y) { return a + mul(V2((float)x, (float)y), cell); };
	auto look = [&](int x, int y) -> Sq & {
		Sq &s = S[sq(x, y)];
		if (std::isnan(s.y)) s.y = ground(spot(x, y));
		return s;
	};
	Sq &s0 = S[sq(0, 0)];
	s0.y = ground(a);
	s0.d = 0;
	Heap heap;
	heap.push({ 0.0, 0, 0, 0 });
	bool came = false;
	double came_e = 0;
	int came_x = 0, came_y = 0, looked = 0;
	while (!heap.h.empty() && looked < most) {
		Item top = heap.pop();
		if (top.kind == 1) {
			Poly back = { goal };
			int x = came_x, y = came_y;
			while (x || y) {
				back.push_back(spot(x, y));
				const Sq &s = S[sq(x, y)];
				x = s.fx;
				y = s.fy;
			}
			back.push_back(a);
			std::reverse(back.begin(), back.end());
			auto straight = [&](V2 p, V2 q) {
				if (!dry(p, q)) return false;
				double d = dist(p, q);
				int n = std::max(1, (int)ceil(d));
				double was = ground(p);
				for (int k = 1; k <= n; k++) {
					V2 w = lerp2(p, q, (double)k / n);
					double y2 = ground(w);
					if (steep(was, y2, d / n) || in_walls(w, walls, keep)) return false;
					was = y2;
				}
				return true;
			};
			Found out;
			out.ok = true;
			out.effort = top.e;
			out.pts.push_back(back[0]);
			int i = 0, n = (int)back.size();
			while (i < n - 1) {
				int to = i + 1;
				for (int j = std::min(n - 1, i + 14); j > i + 1; j--)
					if (straight(back[i], back[j])) { to = j; break; }
				out.pts.push_back(back[to]);
				i = to;
			}
			return out;
		}
		const int cx = top.a, cy = top.b;
		double yc, d;
		{
			Sq &c = S[sq(cx, cy)];
			if (c.done) continue;
			c.done = true;
			yc = c.y;
			d = c.d;
		}
		looked++;
		V2 p = spot(cx, cy);
		bool wall = false;
		if (cx || cy) {
			double l = look(cx - 1, cy).y, r = look(cx + 1, cy).y, u = look(cx, cy - 1).y, w = look(cx, cy + 1).y;
			wall = len(V2((float)(r - l), (float)(w - u))) > max_grade * 2.0 * cell;
		}
		for (int dx = -1; dx <= 1; dx++)
			for (int dz = -1; dz <= 1; dz++) {
				const int nx = cx + dx, ny = cy + dz;
				if (nx == gx && ny == gy) {
					double e = d + dist(p, goal) * metre + std::fabs(goal_y - yc) * climb + 0.0;
					if ((!came || e < came_e) && std::fabs(goal_y - yc) <= r_step && dry(p, goal)) {
						came = true;
						came_x = cx;
						came_y = cy;
						came_e = e;
						heap.push({ e, 1, 0, 0 });
					}
				}
				if (wall || (dx == 0 && dz == 0)) continue;
				V2 q = spot(nx, ny);
				if (!box.has_point(q) || dist(q, a) > far) continue;
				Sq &n = look(nx, ny);
				double step = cell * (dx == 0 || dz == 0 ? 1.0 : 1.41421);
				if (steep(yc, n.y, step)) continue;
				double e = d + step * metre + std::fabs(n.y - yc) * climb;
				if (e < n.d && !in_walls(q, walls, keep) && next_dry(p, yc, q, n.y)) {
					n.d = e;
					n.fx = cx;
					n.fy = cy;
					heap.push({ e + dist(q, goal) * metre, 0, nx, ny });
				}
			}
	}
	return none;
}

Found RioWorld::by_ground(V2 a, V2 b, double yb, double far) const {
	return over_ground(a, b, yb, far, walls_in(R2(a, V2()).expand(b).grow((float)r_beyond), a, b), r_most);
}

Found RioWorld::round(V2 a, double ya, V2 b, double yb) const {
	auto key = std::make_tuple(a.x, a.y, b.x, b.y, yb);
	Found r;
	bool known = false;
	{
		std::lock_guard<std::mutex> g(lock);
		auto k = rounds.find(key);
		if (k != rounds.end()) { r = k->second; known = true; }
	}
	if (!known) {
		double by = ground(b);
		for (int k = 0; k < 8; k++) by = maxd(by, ground(b + mul(from_angle(TAUD * k / 8.0), r_cell)));
		if (yb - by > r_step) return Found();
		r = by_ground(a, b, yb, dist(a, b) + r_beyond);
		std::lock_guard<std::mutex> g(lock);
		rounds[key] = r;
	}
	if (r.ok) r.effort = r.effort + std::fabs(ya - ground(a)) * climb;
	return r;
}

Array RioWorld::t_round(Vector2 a, double ya, Vector2 b, double yb) const {
	Found r = round(a, ya, b, yb);
	return r.ok ? Array::make(packed(r.pts), r.effort) : Array();
}
Variant RioWorld::t_crosses(Vector2 a, Vector2 b, Vector2 c, Vector2 d) const {
	V2 x;
	return crosses(a, b, c, d, &x) ? Variant(x) : Variant();
}

void RioWorld::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_numbers", "numbers"), &RioWorld::set_numbers);
	ClassDB::bind_method(D_METHOD("set_isles", "isles", "numbers"), &RioWorld::set_isles);
	ClassDB::bind_method(D_METHOD("set_terraces", "cells", "box", "some"), &RioWorld::set_terraces);
	ClassDB::bind_method(D_METHOD("set_pads", "pads", "stands"), &RioWorld::set_pads);
	ClassDB::bind_method(D_METHOD("set_shore", "decks", "sides", "lines", "joints", "quays"), &RioWorld::set_shore);
	ClassDB::bind_method(D_METHOD("set_solid", "solid"), &RioWorld::set_solid);
	ClassDB::bind_method(D_METHOD("height", "at"), &RioWorld::t_height);
	ClassDB::bind_method(D_METHOD("dry", "a", "b"), &RioWorld::dry);
	ClassDB::bind_method(D_METHOD("clear", "a", "b"), &RioWorld::clear);
	ClassDB::bind_method(D_METHOD("beside", "at"), &RioWorld::beside);
	ClassDB::bind_method(D_METHOD("deck_at", "at"), &RioWorld::deck_at);
	ClassDB::bind_method(D_METHOD("steepest", "way"), &RioWorld::t_steepest);
	ClassDB::bind_method(D_METHOD("round", "a", "ya", "b", "yb"), &RioWorld::t_round);
	ClassDB::bind_method(D_METHOD("in_poly", "p", "poly"), &RioWorld::t_in_poly);
	ClassDB::bind_method(D_METHOD("crosses", "a", "b", "c", "d"), &RioWorld::t_crosses);
}
