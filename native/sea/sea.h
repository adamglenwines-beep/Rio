// O15 (28 Dec 2026), A TRIAL: how high the sea is at a spot, and how a boat lies on it. The same sums as scripts/sea.gd (height_at, calm_at, bend, drawn_square and the
// middle of _all_afloat), in the same order and with the same kinds of numbers (GDScript: a number by itself is a double, the parts of a vector are floats), so that every answer is the same to the last bit.
#pragma once
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <godot_cpp/variant/transform3d.hpp>
#include <vector>

class RioSea : public godot::RefCounted {
	GDCLASS(RioSea, godot::RefCounted)
	struct Wave { godot::Vector2 dir; double k, height, reach, omega, phase, length; };
	struct Isle { double hw; godot::Vector2 at, shift; };
	std::vector<Wave> waves;
	std::vector<Isle> isles; // without the first one
	double home = 0.0; // the first island's half width with its margin
	bool several = false;
	godot::PackedFloat32Array shore; // the shore map: metres from the land
	int sw = 0, sh = 0;
	godot::Vector4 rect;
	double rest_y = 0, shore_min = 0, calm_from = 2, calm_to = 34, bend_m = 0, set_k = 0, set_w = 0, set_amount = 0, set_from = 25;
	godot::Vector2 set_dir;
	bool bends = true;
	double cell = 1, inner = 56, grow = 1.07;
	// in this picture
	double t = 0, zoom = 1, far_from = 400, far_to = 1000;
	godot::Vector3 pos;
	godot::Vector2 eye;
	bool seen = false, polish = false;
	double _roll = 0, _pitch = 0;

	double calm_at(godot::Vector2 p) const;
	godot::Vector2 bend(godot::Vector2 p) const;
	double square(godot::Vector2 p) const;

protected:
	static void _bind_methods();

public:
	void set_waves(const godot::PackedFloat64Array &list, const godot::PackedFloat64Array &n, godot::Vector2 dir); // seven numbers a wave; the rest in the order of the script's hand-over
	void set_shore(const godot::PackedFloat32Array &map, int w, int h, godot::Vector4 r);
	void set_isles(double home_half, const godot::PackedFloat64Array &list, bool many); // five numbers an island
	void picture(double now, double z, godot::Vector3 at, godot::Vector2 cam, bool cam_seen, bool polished, double from, double to);
	double height_at(godot::Vector2 p, double when, bool drawn) const;
	godot::Transform3D ride(const godot::Transform3D &base, double half_len, double half_wid, double calm, double lifts, double tips, double follow, double tip, double most, double wet, double lean, godot::Vector2 sway, double slow);
	double roll() const { return _roll; }
	double pitch() const { return _pitch; }
};
