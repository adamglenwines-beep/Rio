// see preview.py
#define GLM_FORCE_SWIZZLE
#define GLM_ENABLE_EXPERIMENTAL
#include <glm/glm.hpp>
#include <glm/gtc/matrix_transform.hpp>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <map>
#include <sstream>
#include <string>
#include <vector>
using namespace glm; using std::string; using std::vector;
struct Tex { int n = 0; vector<unsigned char> d; bool srgb = false;
	void load(string p, bool s) { std::ifstream f(p, std::ios::binary); if (!f) return; d.assign(std::istreambuf_iterator<char>(f), {}); n = int(sqrt(d.size() / 4)); srgb = s; } };
static vec4 texture(const Tex &t, vec2 uv) {
	if (!t.n) return vec4(0.7f, 0.7f, 0.7f, 0.5f);
	vec2 q = fract(uv) * float(t.n); int x = min(int(q.x), t.n - 1), y = min(int(q.y), t.n - 1); const unsigned char *p = &t.d[(y * t.n + x) * 4];
	vec4 c(p[0] / 255.f, p[1] / 255.f, p[2] / 255.f, p[3] / 255.f); if (t.srgb) { vec3 l = pow(vec3(c), vec3(2.2f)); c = vec4(l, c.a); } return c; }
const float PI = 3.14159265f, TAU = 6.2831853f;
static vec3 VERTEX, NORMAL, TANGENT, BINORMAL; static vec2 UV, UV2; static vec4 CUSTOM0, CUSTOM1, CUSTOM2; static mat4 MODEL_MATRIX(1.f), INV_VIEW_MATRIX, PROJECTION_MATRIX; static vec2 VIEWPORT_SIZE;
static vec3 ALBEDO, BACKLIGHT, NORMAL_MAP; static float ALPHA, ROUGHNESS, SPECULAR;
//SHADER
static void put(string n, const float *v) {
//SETS
}
struct V { vec4 p; vec3 w, n, t, b; vec2 uv, uv2; vec4 data; float dim; vec2 rope; };
int main(int c, char **a) {
	string dir = a[1], id = a[2]; int W = atoi(a[3]) * 2, H = atoi(a[4]) * 2; vector<float> q; for (int i = 6; i < c; i++) q.push_back(atof(a[i]));
	while (q.size() < 11) q.push_back(0); if (q.size() < 12) q.push_back(5.f); if (q.size() < 13) q.push_back(0);
	{ std::ifstream f(dir + "/" + id + ".uni"); string l; while (std::getline(f, l)) { std::stringstream s(l); string n; int k; float v[4]; s >> n >> k; for (int i = 0; i < k; i++) s >> v[i]; put(n, v); } }
	colour.load(dir + "/sail_c.webp.raw", true); bumps.load(dir + "/sail_n.webp.raw", false);
	sail = vec4(q[0], q[1], q[2], q[3]); trim = vec4(q[4], q[5], q[6], 0.f); clock_ = q[7];
	float y = radians(q[8]), p = radians(q[9]); vec3 look(0, q[11], 0); if (const char *e = getenv("AT")) sscanf(e, "%f,%f", &look.x, &look.z); vec3 eye = look + vec3(sin(y) * cos(p), sin(p), cos(y) * cos(p)) * q[10];
	mat4 view = lookAt(eye, look, vec3(0, 1, 0)); INV_VIEW_MATRIX = inverse(view); PROJECTION_MATRIX = perspective(radians(40.f), float(W) / H, .2f, 3000.f); VIEWPORT_SIZE = vec2(W, H) / 2.f;
	mat4 VP = PROJECTION_MATRIX * view; vec3 sun = normalize(vec3(.55f, .75f, .45f));
	vector<vec3> img(W * H); vector<float> z(W * H, 1e9f);
	for (int j = 0; j < H; j++) for (int i = 0; i < W; i++) {                            // sky and sea
		vec4 f = inverse(VP) * vec4((i + .5f) / W * 2 - 1, 1 - (j + .5f) / H * 2, 1, 1); vec3 d = normalize(vec3(f) / f.w - eye); img[j * W + i] = d.y > 0 ? mix(vec3(.55f, .66f, .78f), vec3(.3f, .45f, .7f), d.y) : vec3(.035f, .13f, .22f); }
	auto tri = [&](const V *v, auto shade, bool blend) {
		vec3 s[3]; for (int i = 0; i < 3; i++) { if (v[i].p.w < .2f) return; s[i] = vec3((v[i].p.x / v[i].p.w * .5f + .5f) * W, (.5f - v[i].p.y / v[i].p.w * .5f) * H, 1 / v[i].p.w); }
		float A = (s[1].x - s[0].x) * (s[2].y - s[0].y) - (s[2].x - s[0].x) * (s[1].y - s[0].y); if (fabs(A) < 1e-9f) return;
		int x0 = max(0, int(min(s[0].x, min(s[1].x, s[2].x)))), x1 = min(W - 1, int(max(s[0].x, max(s[1].x, s[2].x))) + 1), y0 = max(0, int(min(s[0].y, min(s[1].y, s[2].y)))), y1 = min(H - 1, int(max(s[0].y, max(s[1].y, s[2].y))) + 1);
		for (int j = y0; j <= y1; j++) for (int i = x0; i <= x1; i++) { float X = i + .5f, Y = j + .5f;
			float w1 = ((X - s[0].x) * (s[2].y - s[0].y) - (s[2].x - s[0].x) * (Y - s[0].y)) / A, w2 = ((s[1].x - s[0].x) * (Y - s[0].y) - (X - s[0].x) * (s[1].y - s[0].y)) / A, w0 = 1 - w1 - w2;
			if (w0 < 0 || w1 < 0 || w2 < 0) continue; float iz = w0 * s[0].z + w1 * s[1].z + w2 * s[2].z, d = 1 / iz; if (d >= z[j * W + i]) continue;
			vec3 b(w0 * s[0].z * d, w1 * s[1].z * d, w2 * s[2].z * d); vec4 o = shade(v, b, A > 0); if (o.a <= .004f) continue;
			img[j * W + i] = mix(img[j * W + i], vec3(o), o.a); if (!blend || o.a > .97f) z[j * W + i] = d; } };
	auto lit = [&](vec3 n, vec3 alb, vec3 back) { float l = dot(n, sun); return alb * (vec3(1.9f, 1.75f, 1.5f) * max(l, 0.f) + vec3(.36f, .44f, .56f) * (.7f + .3f * n.y)) / 1.6f + back * vec3(1.9f, 1.75f, 1.5f) * max(-l, 0.f) / 1.6f; };
	{ Tex hc, hm; hc.load(dir + "/" + id + "_c.webp.raw", true); hm.load(dir + "/" + id + "_m.webp.raw", false);
		std::ifstream f(dir + "/" + id + ".hull", std::ios::binary); vector<char> d((std::istreambuf_iterator<char>(f)), {}); const float *r = (const float *)d.data(); size_t n = d.size() / 40;
		for (size_t i = 0; i + 2 < n; i += 3) { V v[3]; for (int k = 0; k < 3; k++) { const float *e = r + (i + k) * 10; v[k].w = vec3(e[0], e[1], e[2]); v[k].n = vec3(e[3], e[4], e[5]); v[k].data = vec4(e[6], e[7], e[8], e[9]); v[k].p = VP * vec4(v[k].w, 1); }
			tri(v, [&](const V *v, vec3 b, bool) { vec3 w = v[0].w * b.x + v[1].w * b.y + v[2].w * b.z; if (w.y < 0) return vec4(0); vec3 n = normalize(v[0].n * b.x + v[1].n * b.y + v[2].n * b.z); if (dot(n, eye - w) < 0) n = -n;
				vec4 e = v[0].data * b.x + v[1].data * b.y + v[2].data * b.z; vec3 alb = vec3(e); if (e.w < .5f) { vec4 t = texture(hc, vec2(e.x, e.y)); vec4 m = texture(hm, vec2(e.x, e.y)); vec3 pt = id == "leudo" ? (e.z > .5f ? vec3(.75f, .71f, .57f) : vec3(.015f, .022f, .033f)) : (e.z > .5f ? vec3(.015f, .095f, .32f) : vec3(.71f, .71f, .66f)); alb = vec3(t) * mix(vec3(.86f), pt * 1.22f, m.r) * mix(1.f, m.g, .75f); } return vec4(lit(n, alb, vec3(0)), 1); }, false); } }
	std::ifstream f(dir + "/" + id + ".rig", std::ios::binary); int n; f.read((char *)&n, 4); vector<vec3> vv(n), nn(n); vector<vec2> u(n), u2(n); vector<vec4> c0(n), c1(n), c2(n);
	f.read((char *)vv.data(), n * 12); f.read((char *)nn.data(), n * 12); f.read((char *)u.data(), n * 8); f.read((char *)u2.data(), n * 8); f.read((char *)c0.data(), n * 16); f.read((char *)c1.data(), n * 16); f.read((char *)c2.data(), n * 16);
	vector<int> ix; for (int k = 0; k <= int(q[12]); k++) { int m; f.read((char *)&m, 4); ix.resize(m); f.read((char *)ix.data(), m * 4); }
	vector<V> o(n); vector<int> wh(n); for (int i = 0; i < n; i++) { VERTEX = vv[i]; NORMAL = nn[i]; UV = u[i]; UV2 = u2[i]; CUSTOM0 = c0[i]; CUSTOM1 = c1[i]; CUSTOM2 = c2[i]; vertex(); o[i] = {VP * vec4(VERTEX, 1), VERTEX, NORMAL, TANGENT, BINORMAL, UV, UV2, v_data, v_dim, v_rope}; wh[i] = what; }
	if (const char *e = getenv("EXPORT")) {                          // the rig as it stands, for Blender (icon_boat.py): each corner's place, u, v, what, trim, sail data, how strong
		FILE *g = fopen(e, "wb"); for (int i : ix) { float r[12] = {o[i].w.x, o[i].w.y, o[i].w.z, o[i].uv.x, o[i].uv.y, float(wh[i]), o[i].uv2.x, o[i].data.x, o[i].data.y, o[i].data.z, o[i].data.w, o[i].dim}; fwrite(r, 4, 12, g); } fclose(g); }
	int back = 0, front = 0;
	for (int pass = 0; pass < 2; pass++) for (size_t i = 0; i < ix.size(); i += 3) { if ((wh[ix[i]] == 1) != (pass == 1)) continue; V v[3] = {o[ix[i]], o[ix[i + 1]], o[ix[i + 2]]}; int kind = wh[ix[i]];
		tri(v, [&](const V *v, vec3 b, bool cw) { auto L = [&](auto m) { return v[0].*m * b.x + v[1].*m * b.y + v[2].*m * b.z; }; what = kind; UV = L(&V::uv); UV2 = L(&V::uv2); v_data = L(&V::data); v_dim = L(&V::dim); v_rope = L(&V::rope); vec3 n = normalize(L(&V::n)), t = normalize(L(&V::t)), bi = normalize(L(&V::b)), w = L(&V::w);
			ALPHA = 1; BACKLIGHT = vec3(0); fragment(); vec3 m = NORMAL_MAP * 2.f - 1.f; float s = cw ? 1.f : -1.f; if (dot(n * s, eye - w) < -.35f * length(eye - w)) back++; else front++;
			vec3 N = normalize(t * m.x + bi * m.y * 1.f + n * max(m.z, .1f)) * s; return vec4(lit(N, ALBEDO, BACKLIGHT), ALPHA); }, pass == 1); }
	if (back > front / 8) fprintf(stderr, "%s: %d dots of %d show the wrong side: triangles wound the wrong way\n", id.c_str(), back, back + front);
	FILE *g = fopen(a[5], "wb"); fprintf(g, "P6\n%d %d\n255\n", W / 2, H / 2); auto T = [](vec3 x) { x = x * 1.05f; x = (x * (2.51f * x + .03f)) / (x * (2.43f * x + .59f) + .14f); return pow(clamp(x, 0.f, 1.f), vec3(1 / 2.2f)); };
	for (int j = 0; j < H / 2; j++) for (int i = 0; i < W / 2; i++) { vec3 s(0); for (int k = 0; k < 4; k++) s += T(img[(j * 2 + k / 2) * W + i * 2 + k % 2]); s = s * 63.75f; unsigned char o[3] = {(unsigned char)s.x, (unsigned char)s.y, (unsigned char)s.z}; fwrite(o, 1, 3, g); }
	fclose(g);
}
