// The small sums the game's rules are made of, exactly as the engine and GDScript do them: a point is two 32-bit numbers, everything else is
// 64-bit, and the engine's own functions are written out here so that nothing is asked across the border. (From Godot 4.7.2, core/math, MIT licence.)
#pragma once
#include <godot_cpp/variant/rect2.hpp>
#include <godot_cpp/variant/vector2.hpp>
#include <godot_cpp/variant/vector2i.hpp>
#include <cmath>
#include <cstdint>
#include <unordered_map>
#include <vector>

using V2 = godot::Vector2;
using V2i = godot::Vector2i;
using R2 = godot::Rect2;
using Poly = std::vector<V2>;

static const double INFD = INFINITY;
static const double TAUD = 6.2831853071795864769252867666;

static inline float dist2(V2 a, V2 b) { return (a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y); }
static inline float dist(V2 a, V2 b) { return sqrtf(dist2(a, b)); }
static inline float len(V2 a) { return sqrtf(a.x * a.x + a.y * a.y); }
static inline float dot(V2 a, V2 b) { return a.x * b.x + a.y * b.y; }
static inline float cross(V2 a, V2 b) { return a.x * b.y - a.y * b.x; }
static inline V2 orth(V2 a) { return V2(a.y, -a.x); }
static inline V2 mul(V2 a, double t) { return a * (float)t; }
static inline V2 norm(V2 a) {
	if (!std::isfinite(a.x) || !std::isfinite(a.y)) return V2();
	float l = a.x * a.x + a.y * a.y;
	if (l == 0) return V2();
	l = sqrtf(l);
	return V2(a.x / l, a.y / l);
}
static inline V2 lerp2(V2 a, V2 b, double w) {
	float t = (float)w;
	return V2(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t);
}
static inline V2 from_angle(double a) { return V2(cosf((float)a), sinf((float)a)); }
static inline double lerpd(double a, double b, double t) { return a + (b - a) * t; }
static inline double maxd(double a, double b) { return a > b ? a : b; }
static inline double mind(double a, double b) { return a < b ? a : b; }
static inline double clampd(double v, double lo, double hi) { return v < lo ? lo : (v > hi ? hi : v); }
static inline double fposmodd(double x, double y) {
	double v = fmod(x, y);
	if ((v < 0 && y > 0) || (v > 0 && y < 0)) v += y;
	v += 0.0;
	return v;
}

static inline V2 closest(V2 q, V2 a, V2 b) {
	V2 p(q.x - a.x, q.y - a.y), n(b.x - a.x, b.y - a.y);
	float l2 = n.x * n.x + n.y * n.y;
	if (l2 < 1e-20f) return a;
	float d = dot(n, p) / l2;
	if (d <= 0.0f) return a;
	if (d >= 1.0f) return b;
	return V2(a.x + n.x * d, a.y + n.y * d);
}
static inline bool near_eq(float l, float r) {
	if (l == r) return true;
	float tol = 0.00001f * fabsf(l);
	if (tol < 0.00001f) tol = 0.00001f;
	return fabsf(l - r) < tol;
}
static inline bool crosses(V2 fa, V2 ta, V2 fb, V2 tb, V2 *res) {
	V2 B(ta.x - fa.x, ta.y - fa.y), C(fb.x - fa.x, fb.y - fa.y), D(tb.x - fa.x, tb.y - fa.y);
	float ab = B.x * B.x + B.y * B.y;
	if (ab <= 0) return false;
	V2 Bn(B.x / ab, B.y / ab);
	C = V2(C.x * Bn.x + C.y * Bn.y, C.y * Bn.x - C.x * Bn.y);
	D = V2(D.x * Bn.x + D.y * Bn.y, D.y * Bn.x - D.x * Bn.y);
	const float E = (float)0.00001;
	if ((C.y < -E && D.y < -E) || (C.y > E && D.y > E)) return false;
	if (near_eq(C.y, D.y)) return false;
	float pos = D.x + (C.x - D.x) * D.y / (D.y - C.y);
	if (pos < 0 || pos > 1) return false;
	if (res) *res = V2(fa.x + B.x * pos, fa.y + B.y * pos);
	return true;
}
static inline bool in_poly(V2 p, const Poly &poly) {
	const int c = (int)poly.size();
	if (c < 3) return false;
	V2 far(-1e20f, -1e20f), opp(1e20f, 1e20f);
	for (const V2 &q : poly) {
		far = V2(far.x > q.x ? far.x : q.x, far.y > q.y ? far.y : q.y);
		opp = V2(opp.x < q.x ? opp.x : q.x, opp.y < q.y ? opp.y : q.y);
	}
	far = V2(far.x + (far.x - opp.x) * (float)1.221313, far.y + (far.y - opp.y) * (float)1.512312);
	int n = 0;
	for (int i = 0; i < c; i++) {
		V2 r;
		if (crosses(poly[i], poly[i + 1 == c ? 0 : i + 1], p, far, &r)) {
			n++;
			if (near_eq(r.x, p.x) && near_eq(r.y, p.y)) return true;
		}
	}
	return n & 1;
}
static inline int64_t sq(int64_t x, int64_t y) { return (x << 32) ^ (y & 0xffffffffLL); }

// GDScript's lists sorted by effort (Households._push and _pop): the same moves, so equal efforts come out in the same order
struct Item { double e; int kind; int a, b; };
struct Heap {
	std::vector<Item> h;
	void push(Item v) {
		h.push_back(v);
		int i = (int)h.size() - 1;
		while (i > 0) {
			int p = (i - 1) >> 1;
			if (h[p].e <= h[i].e) break;
			std::swap(h[p], h[i]);
			i = p;
		}
	}
	Item pop() {
		Item top = h[0], last = h.back();
		h.pop_back();
		if (!h.empty()) {
			h[0] = last;
			int i = 0;
			const int n = (int)h.size();
			while (true) {
				int l = i * 2 + 1, r = l + 1, m = i;
				if (l < n && h[l].e < h[m].e) m = l;
				if (r < n && h[r].e < h[m].e) m = r;
				if (m == i) break;
				std::swap(h[m], h[i]);
				i = m;
			}
		}
		return top;
	}
};
