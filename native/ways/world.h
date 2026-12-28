// What the ways of the town have to know of the world, held on this side: the islands' ground, the player's terraces, the levelled places, the
// decks, quays and houses by the sea. The rules are those of scripts/foot_ways.gd, island.gd, terraces.gd and levelling.gd, line by line.
#pragma once
#include "geo.h"
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/ref.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <map>
#include <mutex>
#include <tuple>
#include <unordered_set>

Poly poly_of(const godot::Variant &v);
godot::PackedVector2Array packed(const Poly &p);
R2 box_of(const Poly &p, double by);

struct Isle {
	V2 at;
	double half = 0, cell = 1;
	int64_t n = 0;
	godot::PackedFloat32Array h_, tw_, sd_;          // (kept so that the numbers stay where they are)
	const float *h = nullptr, *tw = nullptr, *sd = nullptr;
};
struct Band { double E; float w[4]; };
struct Pad { V2 at; double r, y; bool shaped; Poly poly; };
struct Shape { R2 box; Poly poly; };
struct Line { V2 at, dir; double len, walk, walk_w, head_w; };
struct DeckSide { R2 box; std::vector<std::pair<V2, V2>> edges; int line; };
struct Found { bool ok = false; Poly pts; double effort = 0; };

class RioWorld : public godot::RefCounted {
	GDCLASS(RioWorld, godot::RefCounted)

public:
	// the ground
	bool hill = false, island = false, raised = false;
	std::vector<Isle> isles;
	double sea_depth = 0, terrace_step = 1, wall_from = 0, H = 2.4, LEAN = 0.16;
	R2 raised_box;
	std::unordered_map<int, std::unordered_map<int64_t, std::vector<Band>>> cells;
	std::vector<Pad> pads, stands;
	std::unordered_set<int64_t> near;
	// what stands by the sea
	std::vector<Shape> decks, solid;
	std::vector<DeckSide> sides;
	std::vector<Line> lines;
	std::vector<V2> joints;
	std::vector<Poly> quays;
	// numbers of the data files
	double deepest = 0.4, beside_m = 0.35, keep = 0.5, climb = 8, cart_span = 4, walk_width = 1, head_width = 1, deck_up = 0.5, max_grade = 1.2;
	double r_cell = 1.5, r_metre = 2, r_step = 0.6, r_steep = 0.9, r_beyond = 24, r_wade = 30;
	int r_most = 2600, r_tries = 12;

	void set_numbers(const godot::Dictionary &d);
	void set_isles(const godot::Array &list, const godot::Dictionary &d);
	void set_terraces(const godot::Dictionary &c, godot::Rect2 box, bool some);
	void set_pads(const godot::Array &p, const godot::Array &s);
	void set_shore(const godot::Array &decks, const godot::Array &sides, const godot::Array &lines, const godot::PackedVector2Array &joints, const godot::Array &quays);
	void set_solid(const godot::Array &s);

	int which(double x, double z) const;
	double grid(const float *a, double x, double z, double outside) const;
	static double grid_of(const Isle &s, const float *a, double x, double z);
	double coast(double x, double z) const;
	double raised_at(double x, double z) const;
	double bare(double x, double z) const;
	double valley(double x, double z) const;
	double level(double x, double z, double g) const;
	double height(double x, double z) const;
	double ground(V2 p) const { return maxd(0.0, valley(p.x, p.y)); }
	double depth(V2 p) const;
	bool on_deck(V2 p) const;
	double deck_y(const Line &L, V2 p) const;
	double deck_at(V2 p) const;
	double line_dist(const Line &L, V2 q) const;
	bool over_side(V2 a, V2 b) const;
	bool near_side(const R2 &box) const;
	bool dry(V2 a, V2 b) const;
	bool next_dry(V2 a, double ya, V2 b, double yb) const;
	bool clear(V2 a, V2 b) const;
	std::vector<const Shape *> walls_in(const R2 &box, V2 a, V2 b) const;
	static bool in_walls(V2 p, const std::vector<const Shape *> &walls, double keep);
	V2 beside(V2 p) const;
	double steepest(const Poly &way) const;
	bool steep(double ya, double yb, double d) const { return std::fabs(ya - yb) > r_steep * maxd(d, 0.4) + 0.15; }
	Found over_ground(V2 a, V2 goal, double goal_y, double far, const std::vector<const Shape *> &walls, int most) const;
	Found by_ground(V2 a, V2 b, double yb, double far) const;
	Found round(V2 a, double ya, V2 b, double yb) const;

	// for the checks
	double t_height(godot::Vector2 p) const { return height(p.x, p.y); }
	godot::Array t_round(godot::Vector2 a, double ya, godot::Vector2 b, double yb) const;
	double t_steepest(const godot::PackedVector2Array &w) const { return steepest(poly_of(w)); }
	bool t_in_poly(godot::Vector2 p, const godot::PackedVector2Array &q) const { return in_poly(p, poly_of(q)); }
	godot::Variant t_crosses(godot::Vector2 a, godot::Vector2 b, godot::Vector2 c, godot::Vector2 d) const;

protected:
	static void _bind_methods();

private:
	mutable std::map<std::tuple<float, float, float, float, double>, Found> rounds;
	mutable std::mutex lock;
};
