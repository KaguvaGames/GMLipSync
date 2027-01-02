// A goldfish in its tank. Everything in the picture is worked out here, there are no models or pictures. The mouth is the one of sh_radio.
varying vec2 v_uv;
uniform vec2 u_size;      // of the picture
uniform vec4 u_clock;     // time, how open the eyes are, two numbers of the scene
uniform vec3 u_from;      // camera
uniform vec3 u_at;
uniform float u_zoom;
uniform vec3 u_place;     // where the head is
uniform vec4 u_mouth[6];  // open, wide (-1 to 1), round, pressed
uniform vec4 u_mouth2[6]; // teeth on the lip, tongue, head turn, nod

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

float cloud(vec2 p) { return noise(p) * 0.5 + noise(p * 2.03 + 3.1) * 0.26 + noise(p * 4.1 + 7.7) * 0.15 + noise(p * 8.3 + 1.3) * 0.09; }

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

/// A mouth in a head, as in sh_radio. p: from the middle of the mouth, z out of the face. big: half its width at rest. bend: how round
/// the face is. fat: how thick the lips are. Gives the head with the hole in it, and draws lips (4), inside (5), teeth (6) and tongue (7) into r
float mouth(vec3 p, float head, vec4 m, vec2 m2, float big, float bend, float fat, inout vec2 r) {
	float z = p.z + bend * p.x * p.x - 0.075 * m.z;
	vec2 ab = vec2(big * (1.0 + 0.22 * m.y - 0.52 * m.z), 0.004 + 0.62 * big * m.x + 0.17 * big * m.z + 0.022 * m2.x);
	vec2 q = vec2(p.x, p.y + 0.42 * ab.y * m.x - 0.35 * max(m.y, 0.0) * p.x * p.x / big);
	vec2 wide = vec2(ab.x, max(ab.y, 0.12 * ab.x));
	float k = length(q / wide);
	float d = k * (k - 1.0) / max(length(q / (wide * wide)), 0.0001);
	// almost shut it is a line with a bulge
	float x = min(abs(q.x) / ab.x, 1.0);
	float line = length(vec2(max(abs(q.x) - ab.x, 0.0), q.y)) - ab.y * (1.0 - x * x);
	d = mix(line, d, smoothstep(0.14, 0.32, ab.y / ab.x));
	d = max(d, -ab.y);
	float th = 0.034 * fat * (1.0 - 0.35 * m.w) * (1.0 + 0.25 * m.z);
	float hole = max(d, -z - 0.36);
	if (-hole > head) r = near2(r, vec2(-hole - 0.0005, 5.0));     // the walls of the mouth are not skin
	head = max(head, -hole);
	r = near2(r, vec2(max(max(d - 0.02, abs(z + 0.30) - 0.03), -0.2), 5.0));
	float thin = 1.0 - 0.45 * smoothstep(0.55, 1.05, abs(q.x) / ab.x);
	float roll = length(vec2(d, (z - 0.004) * 0.85)) - th * thin;
	r = near2(r, vec2(roll * 0.8, 4.0));
	vec3 t = vec3(p.x, q.y - ab.y + 0.030 + 0.012 * m2.x, z + 0.055 - 0.078 * m2.x);
	float row = box3(t, vec3(ab.x * (0.80 - 0.18 * m2.x), 0.036 * (0.35 + 0.65 * smoothstep(0.004, 0.05, ab.y)), 0.018), 0.012);
	r = near2(r, vec2(max(row, d - 0.012 - 0.03 * m2.x), 6.0));
	vec3 g = vec3(p.x, q.y + ab.y * (0.72 - 0.95 * m2.y), z + 0.13 - 0.06 * m2.y);
	g.yz = turn(g.yz, 0.55 * m2.y);
	r = near2(r, vec2(max(egg(g, vec3(ab.x * 0.62, 0.032 + 0.18 * ab.y, 0.13)), d - 0.01), 7.0));
	return head;
}

#define KEY vec3(-1.3, 4.0, 2.6)
#define NEAR 0.6
#define FAR 7.0

float caustic(vec2 p) {
	float t = u_clock.x * 0.55;
	vec2 i = p - 250.0;
	vec2 o = i;
	float c = 0.0;
	for (int n = 0; n < 4; n++) {
		float k = t * (1.0 - 2.7 / float(n + 1));
		i = o + vec2(cos(k - i.x) + sin(k + i.y), sin(k - i.y) + cos(k + i.x));
		c += 1.0 / length(vec2(o.x / (sin(i.x + k) / 0.005), o.y / (cos(i.y + k) / 0.005)));
	}
	return min(pow(abs(1.17 - pow(c / 4.0, 1.4)), 8.0), 1.5);
}

/// From the world to the fish: z to where it looks
vec3 body(vec3 p) {
	p -= u_place;
	p.xz = turn(p.xz, -0.50 + u_mouth2[0].z);
	p.yz = turn(p.yz, u_mouth2[0].w * 0.7);
	return p;
}

// 1 sand 2 fish 3 stone 4 lips 5 inside 6 teeth 7 tongue 8 eye 9 fins 10 lids
vec2 map(vec3 p) {
	vec3 w = p;
	float sand = (p.y + 0.98 + 0.05 * sin(p.x * 2.3 + 1.0) * sin(p.z * 1.9) + 0.012 * noise(p.xz * 22.0)) * 0.8;
	vec2 r = vec2(sand, 1.0);
	// a castle
	vec3 k = p - vec3(1.45, -1.0, -1.35);
	float far = length(k - vec3(0.0, 0.6, 0.0)) - 1.05;
	if (far < 0.3) {
		vec3 a = vec3(abs(k.x) - 0.42, k.y, k.z);
		float ring = length(a.xz);
		float c = max(ring - 0.20 - 0.035 * step(0.80, a.y), abs(a.y - 0.45) - 0.50);
		c = max(c, -max(0.14 - ring + 0.0, 0.84 - a.y) * 1.0);
		c = max(c, -max(abs(abs(fract(atan(a.z, a.x) / PI * 3.0) - 0.5) - 0.25) * 0.2 - 0.022 + 0.0, 0.86 - a.y));
		c = min(c, box3(k - vec3(0.0, 0.30, 0.0), vec3(0.42, 0.34, 0.12), 0.02));
		c = max(c, -max(length(vec2(k.x, max(k.y - 0.22, 0.0))) - 0.15, abs(k.z) - 0.4));
		c = max(c, -(length(vec2(a.x, a.y - 0.58) * vec2(1.6, 1.0)) - 0.075));
		r = near2(r, vec2(c * 0.7, 3.0));
	} else r = near2(r, vec2(far, 3.0));
	vec3 q = body(p);
	far = length(q - vec3(0.0, 0.0, -0.45)) - 1.55;
	if (far > 0.3) return near2(r, vec2(far, 2.0));
	float t = u_clock.x;
	float jaw = u_mouth[0].x;
	// it bends from side to side as it swims
	vec3 s = q;
	float back = max(0.1 - q.z, 0.0);
	s.x -= 0.15 * back * back * sin(t * 3.4 - back * 1.9);
	float d = egg(s - vec3(0.0, 0.02, -0.25), vec3(0.41, 0.50, 0.72));
	d = melt(d, stick(s, vec3(0.0, 0.03, -0.8), vec3(0.0, 0.03, -1.1), 0.10), 0.2);
	d = melt(d, egg(q - vec3(0.0, -0.01, 0.34), vec3(0.27, 0.22, 0.27)), 0.22);
	d = melt(d, egg(q - vec3(0.0, -0.17 - 0.12 * jaw, 0.29), vec3(0.24, 0.19, 0.28)), 0.14);
	vec3 e = vec3(abs(q.x) - 0.315, q.y - 0.205, q.z - 0.215);
	d = melt(d, length(e + vec3(0.03, 0.0, 0.03)) - 0.165, 0.06);
	r = near2(r, vec2(length(e) - 0.158, 8.0));
	vec3 lid = e;
	lid.yz = turn(lid.yz, 1.45 * u_clock.y - 0.15);
	r = near2(r, vec2(max(length(lid) - 0.172, -lid.y), 10.0));
	vec2 m = vec2(9.0, 4.0);
	d = mouth(q - vec3(0.0, -0.085, 0.590), d, u_mouth[0], u_mouth2[0].xy, 0.175, 1.7, 1.75, m);
	r = near2(r, m);
	r = near2(r, vec2(d, 2.0));
	// fins: thin sheets with waves
	float wave = 0.022 * sin(q.z * 17.0 + q.y * 9.0 - t * 5.0);
	vec2 a = vec2(s.z + 1.42, abs(s.y - 0.03) - 0.34);
	a = turn(a, 0.62);
	float fin = max(abs(s.x + wave) - 0.011, (length(a / vec2(0.50, 0.215 + 0.03 * sin(a.x * 15.0))) - 1.0) * 0.2);
	vec2 b = turn(vec2(s.z + 0.42, s.y - 0.50), -0.28);
	fin = min(fin, max(abs(s.x + wave * 0.6) - 0.011, (length(b / vec2(0.46, 0.27 + 0.02 * sin(b.x * 24.0))) - 1.0) * 0.25));
	vec3 f = vec3(abs(q.x) - 0.36, q.y + 0.20, q.z + 0.02);
	f.xy = turn(f.xy, 0.55 + 0.34 * sin(t * 4.3));
	f.xz = turn(f.xz, 0.5);
	fin = min(fin, max(abs(f.y + wave * 0.5) - 0.011, (length((f.xz - vec2(0.24, 0.0)) / vec2(0.28, 0.17 + 0.015 * sin(f.x * 40.0))) - 1.0) * 0.16));
	vec2 u = vec2(s.z + 0.55, s.y + 0.50);
	fin = min(fin, max(abs(abs(s.x) - 0.10 + wave * 0.5) - 0.011, (length(turn(u, 0.5) / vec2(0.22, 0.13)) - 1.0) * 0.12));
	return near2(r, vec2(fin * 0.62, 9.0));
}

vec3 water(float y) { return mix(vec3(0.010, 0.070, 0.115), vec3(0.055, 0.36, 0.42), smoothstep(-1.3, 1.5, y)); }

float leaf(vec2 p, float x, float tall, float lean) {
	float y = p.y + 1.1;
	float w = 0.085 * (1.0 - y / tall) + 0.05 * sin(y * 9.0 + x * 7.0) * 0.5;
	return max(abs(p.x - x - lean * y * y - 0.06 * sin(u_clock.x * 1.1 + y * 2.0 + x * 3.0) * y) - w, y - tall);
}

vec3 room(vec3 rd, vec2 uv) {
	vec3 h = u_from + rd * ((-3.2 - u_from.z) / min(rd.z, -0.05));
	vec2 p = h.xy;
	vec3 c = water(p.y);
	// light that falls in from above
	vec2 o = p - vec2(-1.3, 4.2);
	float a = atan(o.x, -o.y);
	c += vec3(0.24, 0.52, 0.46) * smoothstep(0.20, 0.72, noise(vec2(a * 13.0 + u_clock.x * 0.11, 1.0)) * noise(vec2(a * 29.0 - u_clock.x * 0.17, 4.0))) * 0.55 * smoothstep(-1.4, 1.8, p.y);
	// weed, out of focus
	float soft = 0.10;
	for (int i = 0; i < 9; i++) {
		float k = float(i);
		float x = -3.4 + k * 0.82 + 0.4 * hash1(vec2(k, 2.0));
		float d = leaf(p, x, 1.5 + 1.5 * hash1(vec2(k, 5.0)), 0.10 * (hash1(vec2(k, 8.0)) - 0.5));
		vec3 g = mix(vec3(0.020, 0.17, 0.10), vec3(0.10, 0.34, 0.07), hash1(vec2(k, 9.0))) * (0.45 + 0.55 * smoothstep(-1.1, 1.3, p.y));
		c = mix(c, mix(g, water(p.y), 0.25), smoothstep(soft, -soft * 0.4, d) * 0.9);
	}
	// soft discs of light
	for (int i = 0; i < 8; i++) {
		float k = float(i);
		vec2 q = p - vec2(-3.0 + 6.0 * hash1(vec2(k, 21.0)), mod(hash1(vec2(k, 22.0)) * 4.0 + u_clock.x * (0.10 + 0.1 * hash1(vec2(k, 23.0))), 4.0) - 1.5);
		float l = length(q);
		float w = 0.06 + 0.10 * hash1(vec2(k, 24.0));
		c += vec3(0.30, 0.62, 0.60) * 0.16 * smoothstep(w, w - 0.03, l) * (0.5 + 0.5 * smoothstep(w * 0.5, w, l));
	}
	return c;
}

float fade(float t) { return 1.0 - 0.80 * smoothstep(3.6, 7.0, t); }

vec3 lit(float id, vec3 hit, vec3 n, vec3 rd, vec3 l, float sh, float ao) {
	vec3 q = body(hit);
	vec3 b = vec3(0.5);
	float gloss = 0.35;
	float tight = 34.0;
	if (id < 1.5) { b = mix(vec3(0.62, 0.48, 0.30), vec3(0.80, 0.70, 0.52), noise(hit.xz * 60.0)) * (0.75 + 0.35 * noise(hit.xz * 9.0)); gloss = 0.0;
		b *= (0.86 - 0.20 * smoothstep(0.66, 0.74, noise(hit.xz * 34.0))) * vec3(1.0, 0.94, 0.84); }
	else if (id < 2.5) {
		// scales in rows, white below
		vec2 g = vec2(q.z * 11.0, atan(q.x, q.y) * 5.2);
		g.y = abs(g.y);
		float row = floor(g.x);
		vec2 f = vec2(fract(g.x), fract(g.y + 0.5 * mod(row, 2.0)) - 0.5);
		float ring = length(vec2(f.x - 0.05, f.y) * vec2(0.95, 1.1));
		float on = smoothstep(0.18, -0.05, q.z);
		b = mix(vec3(1.0, 0.17, 0.010), vec3(1.0, 0.36, 0.025), smoothstep(-0.25, 0.45, q.y + 0.1 * noise(q.yz * 6.0)));
		b = mix(vec3(1.0, 0.80, 0.55), b, smoothstep(-0.42, -0.10, q.y + 0.10 * noise(q.zy * 5.0)));
		b *= 1.0 - 0.38 * on * smoothstep(0.34, 0.56, ring);
		b += vec3(0.25, 0.14, 0.04) * on * smoothstep(0.40, 0.0, ring);
		b = mix(b, vec3(1.0, 0.22, 0.12), 0.55 * smoothstep(0.16, 0.05, length(vec3(abs(q.x) - 0.28, q.y + 0.03, q.z - 0.33))));
		gloss = 0.75;
	}
	else if (id < 3.5) { vec3 k = hit - vec3(1.45, -1.0, -1.35); vec2 g = vec2(atan(k.z, abs(k.x) - 0.42) * 1.6 + 0.5 * mod(floor(k.y * 9.0), 2.0), k.y * 9.0); vec2 f = abs(fract(g) - 0.5); b = mix(vec3(0.52, 0.40, 0.50), vec3(0.66, 0.55, 0.60), noise(floor(g) + 3.0)) * (1.0 - 0.45 * smoothstep(0.42, 0.48, max(f.x, f.y))); gloss = 0.05; }
	else if (id < 4.5) { b = vec3(1.0, 0.20, 0.13); gloss = 1.1; tight = 50.0; }
	else if (id < 5.5) { b = vec3(0.16, 0.012, 0.016); gloss = 0.0; }
	else if (id < 6.5) b = vec3(0.96, 0.93, 0.84);
	else if (id < 7.5) b = vec3(0.90, 0.22, 0.24);
	else if (id < 8.5) b = vec3(0.95, 0.95, 0.90);
	else if (id < 9.5) { float y = atan(q.y - 0.03, -q.z - 0.5); b = mix(vec3(1.0, 0.30, 0.03), vec3(1.0, 0.66, 0.22), 0.5 + 0.5 * sin(y * 70.0)); gloss = 0.3; }
	else b = vec3(0.95, 0.30, 0.03);
	float wrap = id > 8.5 && id < 9.5 ? 0.6 : 0.12;
	float fall = max((dot(n, l) + wrap) / (1.0 + wrap), 0.0);
	float net = 0.62 + 0.95 * caustic(hit.xz * 2.3 + hit.y * 0.9);
	vec3 warm = vec3(1.0, 0.98, 0.86) * 1.75;
	vec3 light = warm * fall * (0.18 + 0.82 * sh) * net;
	light += vec3(0.10, 0.34, 0.42) * ao * (0.75 + 0.45 * n.y);
	light += vec3(0.42, 0.30, 0.16) * ao * max(-n.y, 0.0) * 0.8;
	light += vec3(0.95, 0.72, 0.50) * 0.34 * ao * max(dot(n, normalize(vec3(0.5, 0.1, 1.0))), 0.0);
	vec3 c = b * light;
	vec3 h = normalize(l - rd);
	float edge = pow(1.0 - max(dot(n, -rd), 0.0), 3.0);
	c += warm * gloss * sh * pow(max(dot(n, h), 0.0), tight) * 0.8;
	c += vec3(0.25, 0.85, 0.90) * edge * 0.50 * ao * (id > 1.5 ? 1.0 : 0.2);
	if (id > 8.5 && id < 9.5) c += b * vec3(0.9, 0.5, 0.3) * 0.35;     // light shines through
	if (id > 7.5 && id < 8.5) {
		vec3 e = normalize(vec3(abs(q.x) - 0.315, q.y - 0.205, q.z - 0.215));
		float r = length(e - normalize(vec3(0.34 - sign(q.x) * 0.14, 0.02, 0.86)));
		vec3 i = mix(vec3(1.0, 0.72, 0.10), vec3(0.85, 0.36, 0.03), smoothstep(0.35, 0.62, r));
		c = mix(vec3(0.004), i * light, smoothstep(0.37, 0.40, r));
		c = mix(c, b * light, smoothstep(0.62, 0.66, r));
		c += vec3(2.4) * smoothstep(0.17, 0.12, length(e - normalize(vec3(0.20 - sign(q.x) * 0.25, 0.42, 0.80)))) * sh + vec3(0.5, 0.9, 1.0) * 0.5 * smoothstep(0.14, 0.05, length(e - normalize(vec3(0.5, -0.25, 0.75))));
	}
	return c;
}

/// Bubbles that leave the mouth
vec3 front(vec3 c, vec2 uv, float t, vec3 fw, vec3 rt, vec3 up) {
	vec3 m = vec3(0.0, -0.06, 0.66);
	m.yz = turn(m.yz, -u_mouth2[0].w * 0.7);
	m.xz = turn(m.xz, 0.50 - u_mouth2[0].z);
	m += u_place - u_from;
	for (int i = 0; i < 12; i++) {
		float k = float(i);
		float a = fract(u_clock.x * 0.36 + hash1(vec2(k, 31.0)));
		float no = floor(u_clock.x * 0.36 + hash1(vec2(k, 31.0)));
		float s = hash1(vec2(k, no));
		vec3 w = m + vec3(0.25 * a + 0.10 * sin(a * 9.0 + k) + (s - 0.5) * 0.25, 1.55 * a * (0.8 + 0.4 * s) + 0.05, 0.10 * a);
		float z = dot(w, fw);
		vec2 o = vec2(dot(w, rt), dot(w, up)) * u_zoom / z;
		float r = (0.016 + 0.045 * s) * u_zoom / z * smoothstep(0.0, 0.12, a);
		vec2 q = (uv - o) / max(r, 0.001);
		float l = length(q + 0.05 * sin(q.yx * 3.0 + u_clock.x * 6.0));
		if (l > 1.1 || z > t) continue;
		float in1 = smoothstep(1.03, 0.97, l);
		c = mix(c, c * 0.92 + vec3(0.03, 0.10, 0.11), in1);
		c += vec3(0.50, 0.95, 0.95) * in1 * (0.60 * pow(l, 7.0) * (0.55 + 0.45 * q.y) + 1.4 * smoothstep(0.24, 0.10, length(q - vec2(-0.38, 0.45))) + 0.4 * smoothstep(0.30, 0.1, length(q - vec2(0.35, -0.45))));
	}
	return c;
}

void main() {
	vec2 uv = (v_uv - 0.5) * vec2(u_size.x / u_size.y, -1.0) * 2.0;
	vec3 fw = normalize(u_at - u_from);
	vec3 rt = normalize(cross(fw, vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(rt, fw);
	vec3 rd = normalize(fw * u_zoom + rt * uv.x + up * uv.y);
	vec3 key = KEY;
	// one loop for all: 0 the way to the thing, 1-4 its slope, 5 the shadow of the lamp, 6 how open the place is
	float t = NEAR;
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
			if (d.x < 0.0006 * (1.0 + t) || (steps > 92.0 && d.x < 0.010)) {
				hit = p;
				id = d.y;
				job = 1.0;
				p = hit + vec3(1.0, -1.0, -1.0) * 0.0010;
			} else {
				t += d.x;
				steps += 1.0;
				if (t > FAR || steps > 104.0) break;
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
	vec3 col = room(rd, uv);
	if (job > 0.5) {
		sh = smoothstep(0.35, 1.0, sh);
		vec3 l = normalize(key - hit);
		col = mix(col, lit(id, hit, n, rd, l, sh, ao), fade(t));
	}
	col = front(col, uv, job > 0.5 ? t : FAR, fw, rt, up);
	col = col * (2.51 * col + 0.03) / (col * (2.43 * col + 0.59) + 0.14);
	col = pow(clamp(col, 0.0, 1.0), vec3(0.4545));
	vec2 v = v_uv - 0.5;
	col *= 1.0 - 0.70 * dot(v, v);
	col += (hash1(gl_FragCoord.xy) - 0.5) / 160.0;
	gl_FragColor = vec4(col, 1.0);
}
