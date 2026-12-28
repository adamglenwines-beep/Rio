// The town's walking map (scripts/households.gd and open_ground.gd) on this side: made from the lanes and piazzas, asked for the ways on to it
// from a door (hooks) and for the least effort from there to everywhere (spread). One object = one map. The rules are the scripts', line by line.
#pragma once
#include "world.h"
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>

struct Ground {                                       // OpenGround
	double y = 0;
	Poly outline;
	bool convex = true;
	std::vector<Poly> raws, grown;
	Poly mids, corners, before, after, spots;
	std::vector<float> rads;
	int first = 0, spot_first = 0;
	std::vector<int> gates;
};
struct Hook { int i; double e; bool five = false; bool wet = false; Poly pre; double slope = 0; };
struct Next { std::vector<int> to; std::vector<float> e, s; };

class RioWalk : public godot::RefCounted {
	GDCLASS(RioWalk, godot::RefCounted)

public:
	godot::Dictionary build(const godot::Ref<RioWorld> &world, const godot::Array &lanes, const godot::Array &piazzas, const godot::Dictionary &numbers, bool dry_feet);
	godot::Array hooks(godot::Vector2 at, double y) const;
	godot::Array spread(const godot::Array &from, double max_grade) const;
	godot::Array ask_ahead(const godot::Array &asked_h, const godot::Array &asked_m, const godot::Array &asked_t) const;
	godot::Array links() const;
	godot::PackedVector2Array shut() const { return packed(shut_at); }

protected:
	static void _bind_methods();

private:
	struct Lane {
		Poly pts;
		std::vector<float> ys;
		bool closed, cart, apart, pier, only_ends, ground, both_ends, steps, has_ramp, has_cut, has_led;
		std::vector<uint8_t> ramp, cut;
		V2 led_at;
		double led_far = 0;
	};
	struct Piazza {
		V2 at;
		bool has_outline, has_rim, far;
		std::vector<float> rim;
		double edge_r, y, level;
	};
	struct Tree { std::vector<double> dist; std::vector<int> prev; };

	godot::Ref<RioWorld> W;
	bool dry_on = false;
	double climb, off_lane, join, max_off, cart_span, piazza_edge, tip, join_up, kerb_over;
	double o_reach, o_level, o_touch, o_along, o_step, o_low, o_inset, o_clear, o_corner, o_beside;
	int tries_most;
	std::vector<Lane> L;
	std::vector<Piazza> Z;
	Poly p;
	std::vector<float> y;
	std::vector<Next> nb;
	std::vector<int> net, pz, inner, tips, net_first;
	std::vector<Shape> ramped;
	std::vector<Ground> G;
	std::vector<std::pair<V2, V2>> doors;                // KA9: a building on a quay, by its middle -> the spot before its door
	Poly by_gate;                                        // KA9: from here one leaves a quay by its ways on
	int pier0 = 0, pier1 = 0, pier2 = 0;
	mutable Poly shut_at;
	mutable std::mutex shut_lock;
	std::unordered_map<int64_t, std::vector<int>> cells;
	// spread(): the neighbours in flat lists, and the points with exactly two different ones
	std::vector<int> nfrom, nto, two_a, two_b;
	std::vector<float> neff, nslope, two_ea, two_eb, two_sa, two_sb;

	int net_first_of(int i) const;
	int add(V2 at, double h, int k);
	void link(int a, int b, double slope);
	void unlink(int a, int b);
	void join_lanes();
	void nets();
	void open_grounds(const godot::Array &piazzas);
	void join_far();
	void ready_to_ask();
	void shut_in(V2 at) const;
	double lane_y(int first, const std::vector<float> &cum, double s) const;
	double step_slope(int a, int b) const;
	double by_foot(const Lane &l, V2 q, double most) const { return dist(q, l.led_at) < l.led_far ? mind(most, kerb_over) : most; }
	bool through_ramp(V2 a, V2 b) const;
	static double rim_of(const Piazza &z, double ang);
	bool on_piazza(V2 at, int k) const;

	void ground_of(Ground &g, const godot::Dictionary &shape) const;
	bool turn(Ground &g, V2 at, V2 prev, V2 next) const;
	static Poly grow(const Poly &q, double by);
	static bool taut(const Ground &g, int i, V2 dir);
	static bool has(const Ground &g, V2 q) { return in_poly(q, g.outline); }
	V2 onto(const Ground &g, V2 q, double inset) const;
	V2 onto(const Ground &g, V2 q) const { return onto(g, q, o_inset); }
	double away(const Ground &g, V2 q) const { return has(g, q) ? 0.0 : (double)dist(onto(g, q, 0.0), q); }
	V2 from(const Ground &g, V2 q) const;
	static std::vector<int> inside(const Ground &g, V2 q);
	bool sees(const Ground &g, V2 a, V2 b, const std::vector<int> &ka, const std::vector<int> &kb) const;

	std::vector<int> points_near(V2 at, double most) const;
	std::vector<Hook> work(V2 at, double h) const;
	V2 door_of(V2 at) const;
	bool steps_on(V2 at, double h, int k) const;
	void open_hooks(V2 at, double h, int k, std::vector<Hook> &out, double off) const;
	Hook dry_hook(V2 at, double h, const Hook &was, int n, double most, double off, const std::vector<char> &mine, bool go_round) const;
	std::vector<Hook> own(const std::vector<Hook> &hks, V2 at) const;
	Tree search(const std::vector<Hook> &from, double max_grade) const;
	static godot::Array given(const std::vector<Hook> &h);
	static godot::Array given(const Tree &t);
};
