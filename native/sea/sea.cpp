#include "sea.h"
#include <cmath>
#include <godot_cpp/core/class_db.hpp>
using namespace godot;

void RioSea::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_waves", "list", "numbers", "dir"), &RioSea::set_waves);
	ClassDB::bind_method(D_METHOD("set_shore", "map", "w", "h", "rect"), &RioSea::set_shore);
	ClassDB::bind_method(D_METHOD("set_isles", "home_half", "list", "many"), &RioSea::set_isles);
	ClassDB::bind_method(D_METHOD("picture", "now", "zoom", "at", "cam", "cam_seen", "polished", "from", "to"), &RioSea::picture);
	ClassDB::bind_method(D_METHOD("height_at", "p", "when", "drawn"), &RioSea::height_at);
	ClassDB::bind_method(D_METHOD("ride", "base", "half_len", "half_wid", "calm", "lifts", "tips", "follow", "tip", "most", "wet", "lean", "sway", "slow"), &RioSea::ride);
	ClassDB::bind_method(D_METHOD("roll"), &RioSea::roll);
	ClassDB::bind_method(D_METHOD("pitch"), &RioSea::pitch);
}

void RioSea::set_waves(const PackedFloat64Array &l, const PackedFloat64Array &n, Vector2 dir) {
	waves.clear();
	for (int i = 0; i + 8 <= l.size(); i += 8)
		waves.push_back({ Vector2(real_t(l[i]), real_t(l[i + 1])), l[i + 2], l[i + 3], l[i + 4], l[i + 5], l[i + 6], l[i + 7] });
	rest_y = n[0]; shore_min = n[1]; calm_from = n[2]; calm_to = n[3];
	bends = n[4] > 0.5; bend_m = n[5];
	set_k = n[6]; set_w = n[7]; set_amount = n[8]; set_from = n[9];
	cell = n[10]; inner = n[11]; grow = n[12];
	set_dir = dir;
}

void RioSea::set_shore(const PackedFloat32Array &map, int w, int h, Vector4 r) { shore = map; sw = w; sh = h; rect = r; }

void RioSea::set_isles(double home_half, const PackedFloat64Array &l, bool many) {
	home = home_half; several = many;
	isles.clear();
	for (int i = 0; i + 5 <= l.size(); i += 5)
		isles.push_back({ l[i], Vector2(real_t(l[i + 1]), real_t(l[i + 2])), Vector2(real_t(l[i + 3]), real_t(l[i + 4])) });
}

void RioSea::picture(double now, double z, Vector3 at, Vector2 cam, bool cam_seen, bool polished, double from, double to) {
	t = now; zoom = z; pos = at; eye = cam; seen = cam_seen; polish = polished; far_from = from; far_to = to;
}

Vector2 RioSea::bend(Vector2 p) const {
	if (!bends || bend_m <= 0.0) return p;
	const double x = p.x, y = p.y;
	Vector2 v(real_t(std::sin(y * 0.023 + 1.1) + 0.5 * std::sin(y * 0.061 + x * 0.013)), real_t(std::sin(x * 0.019 + 0.4) + 0.5 * std::sin(x * 0.053 - y * 0.017)));
	return p + v * real_t(bend_m);
}

double RioSea::calm_at(Vector2 p) const {
	if (shore.is_empty()) return 1.0;
	if (several) { // Island.to_map
		if (!(std::fabs(double(p.x)) < home && std::fabs(double(p.y)) < home)) {
			bool in = false;
			for (const Isle &s : isles)
				if (std::fabs(double(p.x) - double(s.at.x)) < s.hw && std::fabs(double(p.y) - double(s.at.y)) < s.hw) { p = p + s.shift; in = true; break; }
			if (!in) return 1.0;
		}
	}
	const double u = Math::clamp((double(p.x) - double(rect.x)) * double(rect.z), 0.0, 1.0) * (sw - 1);
	const double v = Math::clamp((double(p.y) - double(rect.y)) * double(rect.w), 0.0, 1.0) * (sh - 1);
	const double sd = shore[int64_t(v) * sw + int64_t(u)];
	return Math::lerp(shore_min, 1.0, Math::smoothstep(calm_from, calm_to, sd));
}

double RioSea::square(Vector2 p) const {
	const double lx = std::fabs(double(p.x) - double(pos.x)) / zoom, lz = std::fabs(double(p.y) - double(pos.z)) / zoom;
	const double d = lx > lz ? lx : lz;
	return (d < inner ? cell : cell + (d - inner) * (grow - 1.0)) * zoom;
}

double RioSea::height_at(Vector2 p, double when, bool drawn) const {
	if (when < 0.0) when = t;
	Vector2 q = p;
	double h = 0.0, far = 1.0;
	const double sp = drawn ? square(p) : 0.0;
	if (drawn && polish && seen) far = 1.0 - Math::smoothstep(far_from, far_to, double(p.distance_to(eye)));
	if (far <= 0.0) return rest_y;
	float fits[16];
	const int n = int(waves.size());
	for (int i = 0; i < n; i++) fits[i] = float(waves[i].height * (drawn ? Math::smoothstep(4.0 * sp, 8.0 * sp, waves[i].length) : 1.0));
	const bool sets = set_amount > 0.0 && polish;
	for (int step = 0; step < 3; step++) {
		const double calm = calm_at(q) * far;
		Vector2 off;
		const Vector2 qb = bend(q);
		h = 0.0;
		double env = 1.0;
		if (sets) env = 1.0 + set_amount * std::sin(set_k * double(set_dir.dot(q)) - set_w * when + 0.4);
		for (int i = 0; i < n; i++) {
			const double amp = double(fits[i]) * calm;
			if (amp == 0.0) continue;
			const Wave &w = waves[i];
			const double f = w.k * double(w.dir.dot(qb)) - w.omega * when + w.phase;
			off += w.dir * real_t(w.reach * amp * std::cos(f));
			h += amp * (w.length >= set_from ? env : 1.0) * std::sin(f);
		}
		q = p - off;
	}
	return rest_y + h;
}

Transform3D RioSea::ride(const Transform3D &base, double half_len, double half_wid, double calm, double lifts, double tips, double follow, double tip, double most, double wet, double lean, Vector2 sway, double slow) {
	const Vector2 c(base.origin.x, base.origin.z);
	const Vector3 bz = base.basis.get_column(2), bx = base.basis.get_column(0);
	const Vector2 fw = Vector2(bz.x, bz.z).normalized() * real_t(half_len), sd = Vector2(bx.x, bx.z).normalized() * real_t(half_wid);
	const double bow = height_at(c + fw, t, true), stern = height_at(c - fw, t, true), right = height_at(c + sd, t, true), left = height_at(c - sd, t, true);
	const double lift = ((bow + stern + right + left) * 0.25 - rest_y) * follow * wet * Math::lerp(1.0, lifts, calm);
	double up = std::atan2(bow - stern, 2.0 * half_len) * tip * (1.0 - calm);
	double over = std::atan2(right - left, 2.0 * half_wid) * tip * (1.0 - calm);
	if (calm > 0.0) {
		const double late = t * slow;
		up += std::atan2(height_at(c + fw, late, true) - height_at(c - fw, late, true), 2.0 * half_len) * tips * calm;
		over += std::atan2(height_at(c + sd, late, true) - height_at(c - sd, late, true), 2.0 * half_wid) * tips * calm;
	}
	double pitch = Math::clamp(up, -most, most) * wet;
	double roll = Math::clamp(over, -most, most) * wet + lean * wet;
	roll += double(sway.x) * wet;
	pitch += double(sway.y) * wet;
	Transform3D r = base;
	r.basis = base.basis * Basis::from_euler(Vector3(real_t(-pitch), 0.0, real_t(roll)));
	r.origin.y = real_t(double(r.origin.y) + lift);
	_roll = roll; _pitch = pitch;
	return r;
}
