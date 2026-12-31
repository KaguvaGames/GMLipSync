// The night radio of the showcase: two felt puppets. Everything in the picture is worked out here, there are no models or pictures.
varying vec2 v_uv;
uniform vec2 u_size;      // of the picture
uniform vec4 u_clock;     // time, eyes of the frog, eyes of the monster (1 open), the sign (1 on)
uniform vec3 u_from;      // camera
uniform vec3 u_at;
uniform float u_zoom;
uniform vec4 u_moss;      // the frog's mouth: open, wide (-1 to 1), round, pressed
uniform vec4 u_moss2;     // teeth on the lip, tongue, head turn, nod
uniform vec4 u_plum;      // the same for the monster
uniform vec4 u_plum2;

const float PI = 3.14159265;

float hash1(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash1(i), hash1(i + vec2(1.0, 0.0)), f.x), mix(hash1(i + vec2(0.0, 1.0)), hash1(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec2 turn(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

float melt(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}

float egg(vec3 p, vec3 r) {
	float k = length(p / r);
	return k * (k - 1.0) / length(p / (r * r));
}

float stick(vec3 p, vec3 a, vec3 b, float r) {
	vec3 q = p - a;
	vec3 w = b - a;
	return length(q - w * clamp(dot(q, w) / dot(w, w), 0.0, 1.0)) - r;
}

float box3(vec3 p, vec3 b, float r) {
	vec3 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

vec2 near2(vec2 a, vec2 b) { return a.x < b.x ? a : b; }

// what a thing is made of: 1 desk 2 frog 3 frog's belly 4 lip of the frog 5 inside of a mouth 6 teeth 7 tongue 8 eye 9 monster 10 nose, horns
// 11 lip of the monster 12 metal 13 dark foam 14 headphones 15 bow tie 16 lid of the monster 17 hair

/// A mouth in a head. p: from the middle of the mouth, z out of the face. big: half its width at rest. bend: how round the face is.
/// Gives the head with the hole in it, and draws lips, teeth and tongue into r
float mouth(vec3 p, float head, vec4 m, vec2 m2, float big, float bend, float lip, inout vec2 r) {
	float z = p.z + bend * p.x * p.x - 0.075 * m.z;
	vec2 ab = vec2(big * (1.0 + 0.22 * m.y - 0.52 * m.z), 0.004 + 0.62 * big * m.x + 0.17 * big * m.z + 0.022 * m2.x);
	vec2 q = vec2(p.x, p.y + 0.42 * ab.y * m.x - 0.35 * max(m.y, 0.0) * p.x * p.x / big);
	// how far from the opening: one way for a line, one for a round mouth
	vec2 wide = vec2(ab.x, max(ab.y, 0.12 * ab.x));
	float k = length(q / wide);
	float d = k * (k - 1.0) / max(length(q / (wide * wide)), 0.0001);
	float x = min(abs(q.x) / ab.x, 0.999);
	float arc = sqrt(1.0 - x * x);
	float line = abs(q.x) < ab.x ? (abs(q.y) - ab.y * arc) / sqrt(1.0 + min(pow(ab.y / ab.x * x / arc, 2.0), 9.0)) : length(vec2(abs(q.x) - ab.x, q.y));
	d = mix(line, d, smoothstep(0.14, 0.32, ab.y / ab.x));
	d = max(d, -ab.y);
	float th = 0.034 * (1.0 - 0.35 * m.w) * (1.0 + 0.25 * m.z);
	// the hole
	float hole = max(d, -z - 0.36);
	head = max(head, -hole);
	r = near2(r, vec2(max(max(d - 0.02, abs(z + 0.30) - 0.03), -0.2), 5.0));
	// the lips: a soft roll around it, thinner at the corners
	float thin = 1.0 - 0.45 * smoothstep(0.55, 1.05, abs(q.x) / ab.x);
	float roll = length(vec2(d, (z - 0.004) * 0.85)) - th * thin;
	r = near2(r, vec2(roll * 0.8, lip));
	// teeth: the upper row, that comes down on the lip for F and V
	vec3 t = vec3(p.x, q.y - ab.y + 0.030 + 0.012 * m2.x, z + 0.055 - 0.078 * m2.x);
	float row = box3(t, vec3(ab.x * (0.80 - 0.18 * m2.x), 0.036 * (0.35 + 0.65 * smoothstep(0.004, 0.05, ab.y)), 0.018), 0.012);
	r = near2(r, vec2(max(row, d - 0.012 - 0.03 * m2.x), 6.0));
	// the tongue
	vec3 g = vec3(p.x, q.y + ab.y * (0.72 - 0.95 * m2.y), z + 0.13 - 0.06 * m2.y);
	g.yz = turn(g.yz, 0.55 * m2.y);
	r = near2(r, vec2(max(egg(g, vec3(ab.x * 0.62, 0.032 + 0.18 * ab.y, 0.13)), d - 0.01), 7.0));
	return head;
}

float ear(vec3 p, float side) {    // of the headphones
	return box3(p, vec3(0.045, 0.115, 0.105), 0.045);
}

vec2 moss(vec3 p) {
	p -= vec3(-0.66, 0.0, 0.0);
	float far = length(p - vec3(0.0, 0.95, 0.0)) - 1.02;
	if (far > 0.3) return vec2(far, 2.0);
	p.xz = turn(p.xz, 0.42);
	vec2 r = vec2(egg(p - vec3(0.0, 0.28, -0.05), vec3(0.42, 0.62, 0.36)), 2.0);
	r = near2(r, vec2(egg(p - vec3(0.0, 0.26, 0.04), vec3(0.32, 0.54, 0.32)), 3.0));
	// arms on the desk
	vec3 a = vec3(abs(p.x), p.yz);
	r.x = min(r.x, stick(a, vec3(0.36, 0.52, 0.0), vec3(0.50, 0.17, 0.30), 0.085));
	vec3 h = p - vec3(0.0, 1.08, 0.02);
	h.xz = turn(h.xz, u_moss2.z);
	h.yz = turn(h.yz, u_moss2.w);
	float jaw = u_moss.x;
	float head = egg(h, vec3(0.52, 0.335, 0.42));
	head = melt(head, egg(h - vec3(0.0, -0.13 - 0.15 * jaw, 0.04), vec3(0.46, 0.22, 0.38)), 0.12);
	vec3 e = vec3(abs(h.x) - 0.25, h.y - 0.29, h.z - 0.10);
	head = melt(head, length(e) - 0.170, 0.07);
	float eye = length(e - vec3(0.0, 0.015, 0.045)) - 0.143;
	vec3 lid = e - vec3(0.0, 0.015, 0.045);
	lid.yz = turn(lid.yz, 1.45 * u_clock.y - 0.35);
	float cap = max(length(lid) - 0.156, -lid.y);
	r = near2(r, vec2(eye, 8.0));
	head = min(head, cap);
	vec3 m = h - vec3(0.0, -0.105, 0.418);
	head = mouth(m, head, u_moss, u_moss2.xy, 0.285, 0.95, 4.0, r);
	r = near2(r, vec2(head, h.y < -0.17 - 0.12 * jaw && h.z > 0.0 ? 3.0 : 2.0));
	// two small nostrils
	r = near2(r, vec2(length(vec3(abs(h.x) - 0.055, h.y - 0.085, h.z - 0.425)) - 0.014, 13.0));
	// headphones
	float band = max(length(vec2(length(h.xy * vec2(0.93, 1.0) - vec2(0.0, -0.02)) - 0.53, h.z + 0.10)) - 0.024, -h.y - 0.02);
	r = near2(r, vec2(band, 14.0));
	vec3 q = vec3(abs(h.x) - 0.555, h.y + 0.02, h.z + 0.07);
	r = near2(r, vec2(ear(q, 1.0), 13.0));
	r = near2(r, vec2(box3(q - vec3(0.045, 0.0, 0.0), vec3(0.022, 0.080, 0.070), 0.02), 14.0));
	// a bow tie
	vec3 b = p - vec3(0.0, 0.70, 0.335);
	float w = abs(b.x);
	r = near2(r, vec2(max(box3(vec3(w - 0.085, b.y, b.z), vec3(0.075, 0.022 + 0.42 * w, 0.028), 0.018), -1.0) * 0.8, 15.0));
	r = near2(r, vec2(egg(b, vec3(0.030, 0.034, 0.040)), 15.0));
	return r;
}

vec2 plum(vec3 p) {
	p -= vec3(0.66, 0.0, 0.0);
	float far = length(p - vec3(0.0, 0.98, 0.0)) - 1.08;
	if (far > 0.3) return vec2(far, 9.0);
	p.xz = turn(p.xz, -0.42);
	float tuft = 0.0075 * sin(p.x * 47.0 + 2.0 * sin(p.y * 21.0)) * sin(p.y * 41.0 + 2.0 * sin(p.z * 19.0)) * sin(p.z * 43.0);
	vec2 r = vec2(egg(p - vec3(0.0, 0.26, -0.05), vec3(0.40, 0.64, 0.36)) + tuft, 9.0);
	vec3 a = vec3(abs(p.x), p.yz);
	r.x = min(r.x, stick(a, vec3(0.34, 0.52, 0.0), vec3(0.48, 0.17, 0.30), 0.090) + tuft);
	vec3 h = p - vec3(0.0, 1.13, 0.02);
	h.xz = turn(h.xz, u_plum2.z);
	h.yz = turn(h.yz, u_plum2.w);
	float jaw = u_plum.x;
	float head = egg(h, vec3(0.44, 0.44, 0.40));
	head = melt(head, egg(h - vec3(0.0, -0.20 - 0.13 * jaw, 0.06), vec3(0.37, 0.23, 0.35)), 0.12) + tuft;
	vec3 m = h - vec3(0.0, -0.215, 0.402);
	head = mouth(m, head, u_plum, u_plum2.xy, 0.205, 1.05, 11.0, r);
	// eyes and lids
	vec3 e = vec3(abs(h.x) - 0.145, h.y - 0.105, h.z - 0.315);
	r = near2(r, vec2(length(e) - 0.118, 8.0));
	e.yz = turn(e.yz, 1.45 * u_clock.z - 0.35);
	r = near2(r, vec2(max(length(e) - 0.131, -e.y), 16.0));
	r = near2(r, vec2(head, 9.0));
	r = near2(r, vec2(egg(h - vec3(0.0, -0.045, 0.455), vec3(0.068, 0.056, 0.060)), 10.0));
	// small horns, bent outwards
	vec3 k = vec3(abs(h.x) - 0.24, h.y - 0.40, h.z - 0.02);
	k.xy = turn(k.xy, 0.45 + 0.9 * max(k.y, 0.0));
	r = near2(r, vec2((length(k.xz) - 0.062 * (1.0 - clamp(k.y / 0.23, 0.0, 0.93))) * 0.75 + max(k.y - 0.21, 0.0), 10.0));
	// a tuft of hair
	vec3 c = h - vec3(0.0, 0.43, 0.06);
	float hair = stick(c, vec3(0.0, 0.0, 0.0), vec3(0.03, 0.17, 0.05), 0.030);
	hair = min(hair, stick(c, vec3(-0.03, 0.0, 0.0), vec3(-0.12, 0.13, 0.05), 0.028));
	hair = min(hair, stick(c, vec3(0.04, 0.0, 0.0), vec3(0.14, 0.11, 0.03), 0.028));
	r = near2(r, vec2(hair, 17.0));
	// headphones
	float band = max(length(vec2(length(h.xy * vec2(1.0, 0.98) - vec2(0.0, 0.0)) - 0.475, h.z + 0.09)) - 0.024, -h.y - 0.02);
	r = near2(r, vec2(band, 14.0));
	vec3 q = vec3(abs(h.x) - 0.465, h.y + 0.0, h.z + 0.05);
	r = near2(r, vec2(ear(q, 1.0), 13.0));
	r = near2(r, vec2(box3(q - vec3(0.045, 0.0, 0.0), vec3(0.022, 0.080, 0.070), 0.02), 14.0));
	return r;
}

vec2 mike(vec3 p, float side) {
	vec3 head = vec3(0.30 * side, 0.545, 0.74);
	vec2 r = vec2(stick(p, vec3(0.24 * side, 0.10, 0.72), head - vec3(0.0, 0.10, 0.0), 0.016), 12.0);
	r = near2(r, vec2(max(length(p - vec3(0.24 * side, 0.075, 0.72)) - 0.11, 0.09 - p.y), 12.0));
	vec3 q = p - head;
	q.xz = turn(q.xz, 0.5 * side);
	q.yz = turn(q.yz, -0.30);
	float body = box3(q, vec3(0.070, 0.115, 0.060), 0.058);
	body = max(body, -max(abs(fract(q.y * 26.0) - 0.5) * 0.038 - 0.009, 0.050 - length(q.xz)));
	r = near2(r, vec2(body * 0.85, 12.0));
	r = near2(r, vec2(box3(q, vec3(0.056, 0.10, 0.046), 0.045), 13.0));
	r = near2(r, vec2(max(abs(length(q.xz * vec2(1.0, 1.15)) - 0.074) - 0.006, abs(q.y + 0.01) - 0.012), 14.0));
	return r;
}

vec2 map(vec3 p) {
	vec2 r = vec2(box3(p - vec3(0.0, -0.02, 0.55), vec3(2.6, 0.10, 0.62), 0.03), 1.0);
	r = near2(r, moss(p));
	r = near2(r, plum(p));
	float far = box3(p - vec3(0.0, 0.40, 0.73), vec3(0.46, 0.36, 0.16), 0.0);
	if (far > 0.2) r = near2(r, vec2(far, 12.0));
	else r = near2(r, mike(p, p.x < 0.0 ? -1.0 : 1.0));
	return r;
}

/// The studio behind them, out of focus
vec3 room(vec3 rd) {
	vec3 hit = u_from + rd * ((-2.6 - u_from.z) / min(rd.z, -0.05));
	vec2 p = hit.xy;
	vec3 c = mix(vec3(0.030, 0.016, 0.040), vec3(0.095, 0.036, 0.055), smoothstep(2.6, 0.2, p.y));
	c *= 0.80 + 0.20 * smoothstep(-0.6, 0.6, sin(p.x * 11.0));          // panels on the wall
	// a round window with the moon
	vec2 w = p - vec2(0.05, 1.72);
	float d = length(w);
	vec3 night = mix(vec3(0.030, 0.075, 0.190), vec3(0.010, 0.022, 0.085), clamp(w.y + 0.5, 0.0, 1.0));
	vec2 s = w * 9.0;
	float star = hash1(floor(s));
	night += vec3(0.7, 0.8, 1.0) * smoothstep(0.16, 0.05, length(fract(s) - 0.5)) * step(0.78, star) * (0.35 + 0.25 * sin(u_clock.x * 1.6 + star * 80.0));
	float moon = length(w - vec2(0.10, 0.12));
	night += vec3(1.05, 0.98, 0.78) * smoothstep(0.31, 0.26, moon) * (0.85 - 0.25 * noise(w * 9.0)) + vec3(0.30, 0.34, 0.40) * exp(-moon * 3.6);
	c = mix(c, night, smoothstep(0.80, 0.76, d));
	c = mix(c, vec3(0.26, 0.13, 0.065), smoothstep(0.045, 0.02, abs(d - 0.80)));
	c = mix(c, vec3(0.20, 0.10, 0.05), smoothstep(0.03, 0.01, min(abs(w.x), abs(w.y))) * smoothstep(0.80, 0.78, d));
	// ON AIR
	vec2 a = p - vec2(-1.72, 1.95);
	vec2 b = abs(a) - vec2(0.44, 0.17);
	float sign = length(max(b, 0.0)) + min(max(b.x, b.y), 0.0) - 0.05;
	float on = u_clock.w;
	c += vec3(1.0, 0.10, 0.05) * on * 0.40 * exp(-max(sign, 0.0) * 2.6);
	c = mix(c, mix(vec3(0.10, 0.012, 0.012), vec3(1.10, 0.10, 0.05), on), smoothstep(0.03, -0.01, sign));
	// the letters, a little soft: O N   A I R
	vec2 q = a * vec2(1.0, 1.0);
	float l = abs(length((q - vec2(-0.34, 0.0)) * vec2(1.25, 1.0)) - 0.075);
	vec2 n = q - vec2(-0.16, 0.0);
	l = min(l, max(min(abs(abs(n.x) - 0.055), abs(n.x * 1.45 + n.y) * 0.62), abs(n.y) - 0.085));
	n = q - vec2(0.09, 0.0);
	l = min(l, max(min(abs(abs(n.x) * 1.0 + n.y * 0.36 - 0.032) * 0.95, max(abs(n.y + 0.025), abs(n.x) - 0.05)), abs(n.y) - 0.085));
	n = q - vec2(0.22, 0.0);
	l = min(l, max(abs(n.x), abs(n.y) - 0.085));
	n = q - vec2(0.35, 0.0);
	float bow = abs(length((n - vec2(0.0, 0.040)) * vec2(0.9, 1.0)) - 0.045);
	l = min(l, max(min(abs(n.x + 0.050), min(n.x > -0.05 ? bow : 1.0, abs(n.x - 0.045 + (n.y + 0.085) * 0.75) + (n.y > 0.0 ? 1.0 : 0.0))), abs(n.y) - 0.085));
	c = mix(c, vec3(1.35, 1.10, 0.85) * (0.25 + 0.75 * on), smoothstep(0.024, 0.008, l));
	// fairy lights, far out of focus
	for (int i = 0; i < 2; i++) {
		float y = i == 0 ? 2.42 : 2.95;
		float x = p.x * 2.1 + float(i) * 0.4;
		float cell = floor(x);
		vec2 o = vec2((fract(x) - 0.5) / 2.1, p.y - y + 0.13 * cos(p.x * 1.7 + float(i)) + 0.05 * hash1(vec2(cell, 3.0)));
		float disc = smoothstep(0.125, 0.105, length(o)) * (0.65 + 0.35 * smoothstep(0.06, 0.11, length(o)));
		float t = hash1(vec2(cell, 7.0 + float(i)));
		vec3 tint = t < 0.4 ? vec3(1.0, 0.52, 0.16) : (t < 0.7 ? vec3(1.0, 0.28, 0.22) : vec3(0.25, 0.62, 0.80));
		c += tint * disc * (0.20 + 0.08 * sin(u_clock.x * 1.3 + t * 50.0));
	}
	return c;
}

vec3 paint(float id, vec3 p, inout float rough) {
	float felt = 0.86 + 0.28 * noise(p.xy * 85.0 + p.z * 63.0) * noise(p.yz * 60.0 + 7.0);
	if (id < 1.5) return vec3(0.23, 0.095, 0.045) * (0.72 + 0.45 * noise(vec2(p.x * 1.3, p.z * 22.0) + noise(p.xz * 3.0)));
	if (id < 2.5) {
		vec3 q = p - vec3(-0.66, 0.0, 0.0);
		float spot = smoothstep(0.62, 0.70, noise(q.xy * 7.0 + 3.0 + q.z * 2.0)) * smoothstep(1.02, 1.22, p.y);
		return mix(vec3(0.17, 0.46, 0.085), vec3(0.075, 0.29, 0.060), spot) * felt;
	}
	if (id < 3.5) return vec3(0.68, 0.70, 0.27) * felt;
	if (id < 4.5) return vec3(0.115, 0.32, 0.060) * felt;
	if (id < 5.5) return vec3(0.13, 0.010, 0.018);
	if (id < 6.5) return vec3(0.92, 0.88, 0.78);
	if (id < 7.5) return vec3(0.80, 0.16, 0.19) * felt;
	if (id < 8.5) return vec3(0.90, 0.88, 0.82);
	if (id < 9.5) return mix(vec3(0.34, 0.105, 0.52), vec3(0.50, 0.19, 0.66), noise(p.xy * 26.0 + p.z * 17.0)) * felt;
	if (id < 10.5) return vec3(1.0, 0.46, 0.09) * felt;
	if (id < 11.5) return vec3(0.62, 0.13, 0.42) * felt;
	if (id < 12.5) return vec3(0.62, 0.60, 0.58);
	if (id < 13.5) return vec3(0.022, 0.022, 0.026);
	if (id < 14.5) return vec3(0.86, 0.60, 0.20);
	if (id < 15.5) return vec3(0.75, 0.055, 0.050) * felt;
	if (id < 16.5) return vec3(0.27, 0.075, 0.43) * felt;
	return vec3(0.15, 0.55, 0.62) * felt;
}

void main() {
	vec2 uv = (v_uv - 0.5) * vec2(u_size.x / u_size.y, -1.0) * 2.0;
	vec3 fw = normalize(u_at - u_from);
	vec3 rt = normalize(cross(fw, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(rt, fw);
	vec3 rd = normalize(fw * u_zoom + rt * uv.x + up * uv.y);
	vec3 key = vec3(-1.5, 2.7, 2.6);
	// one loop for all: 0 the way to the thing, 1-4 its slope, 5 the shadow of the lamp, 6 how open the place is
	float t = 1.0;
	float job = 0.0;
	float id = 0.0;
	float steps = 0.0;
	float s = 0.03;
	float sh = 1.0;
	float ao = 0.0;
	float far = 0.0;
	vec3 hit = vec3(0.0);
	vec3 n = vec3(0.0);
	vec3 way = vec3(0.0);
	vec3 start = vec3(0.0);
	vec3 p = u_from + rd * t;
	for (int i = 0; i < 150; i++) {
		vec2 d = map(p);
		if (job < 0.5) {
			if (d.x < 0.0007 * (1.0 + t) || (steps > 92.0 && d.x < 0.012)) {
				hit = p;
				id = d.y;
				job = 1.0;
				p = hit + vec3(1.0, -1.0, -1.0) * 0.0010;
			} else {
				t += d.x;
				steps += 1.0;
				if (t > 7.0 || steps > 104.0) break;
				p = u_from + rd * t;
			}
		} else if (job < 4.5) {
			vec3 e = job < 1.5 ? vec3(1.0, -1.0, -1.0) : (job < 2.5 ? vec3(-1.0, -1.0, 1.0) : (job < 3.5 ? vec3(-1.0, 1.0, -1.0) : vec3(1.0)));
			n += e * d.x;
			job += 1.0;
			e = job < 2.5 ? vec3(-1.0, -1.0, 1.0) : (job < 3.5 ? vec3(-1.0, 1.0, -1.0) : vec3(1.0));
			p = hit + e * 0.0010;
			if (job > 4.5) {
				n = normalize(n);
				start = hit + n * 0.010;
				way = key - start;
				far = length(way);
				way /= far;
				p = start + way * s;
				steps = 0.0;
			}
		} else if (job < 5.5) {
			sh = min(sh, clamp(0.5 + 0.5 * 11.0 * d.x / s, 0.0, 1.0));
			s += clamp(d.x, 0.022, 0.4);
			steps += 1.0;
			if (s > far || sh < 0.01 || steps > 26.0) {
				job = 6.0;
				steps = 0.0;
				s = 0.035;
				p = hit + n * s;
			} else p = start + way * s;
		} else {
			ao += clamp(d.x / s, 0.0, 1.0) * 0.334;
			steps += 1.0;
			if (steps > 2.5) break;
			s *= 2.5;
			p = hit + n * s;
		}
	}

	vec3 col = room(rd);
	if (job > 0.5) {
		float rough = 1.0;
		vec3 base = paint(id, hit, rough);
		sh = smoothstep(0.35, 1.0, sh);
		vec3 l = normalize(key - hit);
		float cloth = (id < 4.5 && id > 1.5) || (id > 8.5 && id < 11.5) || id > 14.5 ? 1.0 : 0.0;
		float wrap = 0.22 * cloth;
		vec3 warm = vec3(1.0, 0.76, 0.50) * 2.9;
		vec3 light = warm * sh * max((dot(n, l) + wrap) / (1.0 + wrap), 0.0);
		vec3 side = normalize(vec3(0.9, 0.45, 0.35));
		light += vec3(0.16, 0.26, 0.55) * 1.35 * ao * max(dot(n, side) * 0.7 + 0.3, 0.0);       // the moon and a screen
		light += vec3(0.16, 0.10, 0.09) * ao * (0.7 + 0.3 * n.y);
		light += vec3(0.30, 0.13, 0.06) * ao * max(-n.y, 0.0) * 0.8;                          // back from the desk
		col = base * light;
		float view = max(dot(n, -rd), 0.0);
		float edge = pow(1.0 - view, 3.0);
		// the sign and the window from behind
		vec3 red = normalize(vec3(-0.75, 0.55, -0.80));
		vec3 blue = normalize(vec3(0.35, 0.60, -0.90));
		col += (vec3(1.0, 0.16, 0.08) * u_clock.w * max(dot(n, red), 0.0) * 1.7 + vec3(0.30, 0.50, 1.0) * max(dot(n, blue), 0.0) * 1.3) * (0.25 + edge * 2.2) * (0.35 + 0.65 * base) * ao;
		if (cloth > 0.5) col += edge * base * 0.75 * ao;       // light in the fibres
		vec3 h = normalize(l - rd);
		float hard = 0.0;
		float tight = 30.0;
		if (id > 3.5 && id < 4.5) { hard = 0.16; tight = 22.0; }
		if (id > 10.5 && id < 11.5) { hard = 0.18; tight = 22.0; }
		if (id > 5.5 && id < 6.5) { hard = 0.7; tight = 70.0; }
		if (id > 6.5 && id < 7.5) { hard = 0.45; tight = 45.0; }
		if (id > 9.5 && id < 10.5) { hard = 0.35; tight = 40.0; }
		if (id < 1.5) { hard = 0.30; tight = 60.0; }
		if (id > 11.5 && id < 12.5) { hard = 2.0; tight = 60.0; }
		if (id > 13.5 && id < 14.5) { hard = 1.3; tight = 50.0; }
		if (id > 12.5 && id < 13.5) hard = 0.10;
		col += warm * hard * sh * pow(max(dot(n, h), 0.0), tight);
		vec3 mirror = reflect(rd, n);
		if (hard > 1.0) col = col * 0.45 + base * (vec3(1.0, 0.72, 0.45) * smoothstep(0.1, 0.9, mirror.y) * 0.9 + vec3(0.10, 0.16, 0.34) * smoothstep(-0.2, 0.8, mirror.x) + vec3(0.8, 0.10, 0.06) * u_clock.w * smoothstep(0.5, 1.0, -mirror.x)) * (0.4 + 0.6 * ao);
		if (id < 1.5) col += vec3(0.30, 0.13, 0.20) * 0.35 * pow(1.0 - view, 4.0) * ao;
		// eyes: a white ball, a coloured ring, black, and the lamp in it
		if (id > 7.5 && id < 8.5) {
			bool frog = hit.x < 0.0;
			vec3 c = hit - (frog ? vec3(-0.66, 0.0, 0.0) : vec3(0.66, 0.0, 0.0));
			c.xz = turn(c.xz, frog ? 0.42 : -0.42);
			c -= frog ? vec3(0.0, 1.08, 0.02) : vec3(0.0, 1.13, 0.02);
			vec2 tn = frog ? u_moss2.zw : u_plum2.zw;
			c.xz = turn(c.xz, tn.x);
			c.yz = turn(c.yz, tn.y);
			c -= frog ? vec3(sign(c.x) * 0.25, 0.305, 0.145) : vec3(sign(c.x) * 0.145, 0.105, 0.315);
			c = normalize(c);
			// they look at each other, and a little at us
			vec2 g = vec2(c.x, c.y) - (frog ? vec2(0.10 - tn.x * 0.5, 0.02) : vec2(-0.10 - tn.x * 0.5, 0.0));
			float r = c.z > 0.0 ? length(g) : 1.0;
			vec3 iris = frog ? vec3(0.90, 0.48, 0.06) : vec3(0.10, 0.52, 0.50);
			vec3 e = mix(vec3(0.004), iris * (0.5 + 0.8 * smoothstep(0.26, 0.46, r)), smoothstep(0.27, 0.30, r));
			e = mix(e, base, smoothstep(0.47, 0.51, r));
			col = e * light + warm * pow(max(dot(n, h), 0.0), 220.0) * 2.2 * sh + vec3(0.25, 0.35, 0.6) * pow(max(dot(mirror, side), 0.0), 24.0) * 0.5;
		}
		if (id > 4.5 && id < 5.5) col *= 0.7;
	}
	// a breath of light in the air
	col += vec3(0.055, 0.026, 0.016) * exp(-2.2 * length(uv - vec2(-0.9, 0.75)));
	col = col * (2.51 * col + 0.03) / (col * (2.43 * col + 0.59) + 0.14);
	col = pow(clamp(col, 0.0, 1.0), vec3(0.4545));
	vec2 v = v_uv - 0.5;
	col *= 1.0 - 0.80 * dot(v, v);
	col += (hash1(gl_FragCoord.xy) - 0.5) / 160.0;
	gl_FragColor = vec4(col, 1.0);
}
