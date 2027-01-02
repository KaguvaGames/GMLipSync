// The paper theatre: every piece of the 2D skeleton is cut out of paper here. The bones themselves are turned in scr_demo_cast.
varying vec2 v_uv;
uniform vec4 u_piece;     // which piece, its width and height in points, 1 draws its shadow
uniform vec4 u_clock;     // time, how open the eyes are, how dark it is behind
uniform vec4 u_mouth;     // open, wide (-1 to 1), round, pressed
uniform vec4 u_mouth2;    // teeth on the lip, tongue
uniform float u_pixel;    // how wide a pixel of the picture is, in points of this piece (not fwidth: Android refuses it)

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
float egg(vec2 p, vec2 r) {
	float k = length(p / r);
	return k * (k - 1.0) / max(length(p / (r * r)), 0.00001);
}
float box2(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
float stick(vec2 p, vec2 a, vec2 b, float r, float s) {
	vec2 q = p - a;
	vec2 w = b - a;
	float h = clamp(dot(q, w) / dot(w, w), 0.0, 1.0);
	return length(q - w * h) - mix(r, s, h);
}
float flower(vec2 p, float r, float n) { return length(p) - r * (0.80 + 0.20 * abs(cos(atan(p.y, p.x) * n * 0.5))); }
float melt(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}

vec3 g_c;
float g_a;
float g_px;
/// Lays a sheet of paper on top: d is how far it is to its edge, in points. lift: how high it lies over the one below
void lay(float d, float up, vec3 c, float lift) {
	// d at the place the light comes from tells how deep the shadow is; up: the same distance a little higher and to the left
	g_c *= 1.0 - 0.55 * smoothstep(lift * 0.9, -lift * 0.7, up) * step(0.01, lift);
	float a = smoothstep(g_px, -g_px, d);
	c *= 1.0 + 0.16 * smoothstep(-2.2, -0.4, d) * clamp((up - d) * 0.35, -1.0, 1.0);
	g_c = mix(g_c, c, a);
	g_a = max(g_a, a);
}

const vec3 BONE = vec3(0.97, 0.92, 0.82);
const vec3 RED = vec3(0.86, 0.10, 0.13);
const vec3 GOLD = vec3(0.98, 0.68, 0.12);
const vec3 PINK = vec3(0.96, 0.20, 0.48);
const vec3 TEAL = vec3(0.06, 0.62, 0.62);
const vec3 BLACK = vec3(0.085, 0.060, 0.105);

// the outlines that are needed twice: for the paper and for its shadow
float skull(vec2 p) { return melt(egg(p - vec2(0.0, -24.0), vec2(108.0, 100.0)), box2(p - vec2(0.0, 48.0), vec2(70.0, 34.0), 26.0), 34.0); }
float jawline(vec2 p) { return max(melt(box2(p - vec2(0.0, 2.0), vec2(70.0 - 0.18 * max(p.y, 0.0) * 1.5, 42.0), 34.0), egg(p - vec2(0.0, 34.0), vec2(36.0, 20.0)), 20.0), -999.0); }
float brim(vec2 p) { p.y += 0.0011 * p.x * p.x; return egg(p - vec2(0.0, 26.0), vec2(196.0, 30.0)); }
float crown(vec2 p) { return box2(p - vec2(0.0, -34.0), vec2(66.0 + 0.16 * p.y, 62.0), 30.0); }
float coat(vec2 p) { return box2(p - vec2(0.0, 34.0), vec2(112.0 - 0.10 * abs(p.y - 30.0), 142.0), 50.0); }
float lips(vec2 p, float more) {
	float w = 46.0 * (1.0 + 0.20 * u_mouth.y - 0.50 * u_mouth.z);
	float h = 1.0 + 42.0 * u_mouth.x + 11.0 * u_mouth.z + 1.5 * u_mouth2.x;
	p.y += 0.0035 * max(u_mouth.y, 0.0) * p.x * p.x - 0.3 * h * 0.0;
	float d = egg(p, vec2(w, max(h, 4.0)));
	if (h < 4.0) d = max(d, abs(p.y) - h);
	return d - more;
}

float shape(float id, vec2 p) {
	if (id < 1.5) return coat(p);
	if (id < 2.5) return stick(p, vec2(0.0, 0.0), vec2(0.0, 118.0), 27.0, 23.0);
	if (id < 3.5) return min(stick(p, vec2(0.0, 0.0), vec2(0.0, 92.0), 23.0, 27.0), min(stick(p, vec2(0.0, 100.0), vec2(0.0, 176.0), 6.0, 7.0), min(box2(p - vec2(0.0, 124.0), vec2(21.0, 19.0), 11.0), egg(p - vec2(0.0, 216.0), vec2(39.0, 50.0)))));
	if (id < 4.5) return jawline(p);
	if (id < 5.5) return skull(p);
	if (id < 6.5) return lips(p, 10.5 * (1.0 - 0.3 * u_mouth.w));
	if (id < 7.5) return min(brim(p), crown(p));
	if (id < 8.5) { vec2 q = vec2(abs(p.x), p.y); return max(length(q - vec2(25.0, 0.0)) - 15.0 + 0.0, -1.0) * 0.0 + min(stick(q, vec2(3.0, 0.0), vec2(34.0, 5.0), 8.5, 6.5), min(stick(q, vec2(34.0, 5.0), vec2(56.0, -5.0), 6.5, 3.5), stick(q, vec2(56.0, -5.0), vec2(54.0, -17.0), 3.5, 1.5))); }
	return 1.0;
}

/// Cut paper on a string: a sheet with holes
float banner(vec2 p, float n) {
	float d = box2(p - vec2(0.0, 44.0), vec2(56.0, 44.0), 2.0);
	d = max(d, -(abs(p.y - 82.0 - 5.0 * cos(p.x * 0.337)) - 0.0 + 0.0) * 0.0 + p.y - 82.0 - 5.0 * cos(p.x * 0.337));
	vec2 q = p - vec2(0.0, 40.0);
	float hole;
	if (n < 0.5) { hole = flower(q, 21.0, 8.0); hole = max(hole, -(length(q) - 8.5)); hole = min(hole, length(q) - 4.0); }
	else if (n < 1.5) { hole = egg(q - vec2(0.0, -3.0), vec2(19.0, 18.0)); hole = min(hole, box2(q - vec2(0.0, 15.0), vec2(11.0, 7.0), 3.0)); hole = max(hole, -min(length(vec2(abs(q.x) - 8.0, q.y + 3.0)) - 5.0, max(abs(q.x) - 2.0, abs(q.y - 6.0) - 3.0))); hole = max(hole, -(abs(fract(q.x / 5.5) - 0.5) * 5.5 - 0.55 + step(abs(q.y - 16.0), 6.0) * -0.2 + 9.0 * step(6.0, abs(q.y - 16.0)))); }
	else { vec2 h = vec2(abs(q.x), q.y + 2.0); hole = max(dot(h - vec2(0.0, 20.0), vec2(0.72, 0.69)), 0.0) > 0.0 ? max(length(h - vec2(10.0, -4.0)) - 12.0, dot(h - vec2(0.0, 20.0), vec2(0.72, 0.69))) : length(h - vec2(10.0, -4.0)) - 12.0; hole = min(hole, max(max(h.x - 20.0, -h.y), dot(h - vec2(0.0, 20.0), vec2(0.76, 0.65)))); }
	vec2 g = vec2(abs(q.x) - 42.0, abs(q.y) - 25.0);
	hole = min(hole, max(abs(g.x) + abs(g.y) - 7.0, -99.0));
	hole = min(hole, length(vec2(abs(q.x) - 30.0, abs(q.y) - 4.0)) - 3.5);
	hole = min(hole, length(vec2(mod(p.x, 12.0) - 6.0, p.y - 9.0)) - 2.6);
	return max(d, -hole);
}

void back(vec2 p) {
	float t = u_clock.x;
	vec2 o = vec2(-7.0, -11.0);
	g_c = mix(vec3(0.090, 0.045, 0.200), vec3(0.36, 0.10, 0.32), smoothstep(0.0, 620.0, p.y));
	// rings of paper behind the moon
	for (int i = 0; i < 4; i++) {
		float k = float(i);
		float r = 420.0 - 78.0 * k;
		vec2 q = p - vec2(640.0, 330.0);
		float w = 1.0 + 0.018 * cos(atan(q.y, q.x) * 26.0 + k * 1.5 + t * 0.12 * (mod(k, 2.0) * 2.0 - 1.0));
		vec3 c = k < 0.5 ? vec3(0.28, 0.085, 0.36) : (k < 1.5 ? vec3(0.46, 0.11, 0.42) : (k < 2.5 ? vec3(0.78, 0.25, 0.36) : vec3(1.0, 0.72, 0.34)));
		lay(length(q) - r * w, length(q + o * 1.2) - r * w, c, 16.0);
	}
	// stars cut out
	for (int i = 0; i < 2; i++) {
		vec2 g = p / (86.0 - 24.0 * float(i));
		float h = hash1(floor(g) + float(i) * 7.0);
		vec2 q = (fract(g) - 0.5) * 2.0;
		if (h > 0.70 && length(p - vec2(640.0, 330.0)) > 430.0) g_c += vec3(1.0, 0.80, 0.45) * 0.55 * smoothstep(0.22, 0.10, pow(abs(q.x), 0.6) * 0.5 + pow(abs(q.y), 0.6) * 0.5) * (0.6 + 0.4 * sin(t * 2.0 + h * 50.0));
	}
	// hills with a cross and agaves
	for (int i = 0; i < 2; i++) {
		float k = float(i);
		float y = 520.0 + 66.0 * k + 26.0 * sin(p.x * 0.0075 + k * 2.4) + 12.0 * sin(p.x * 0.019 + k);
		float u = 520.0 + 66.0 * k + 26.0 * sin((p.x + o.x) * 0.0075 + k * 2.4) + 12.0 * sin((p.x + o.x) * 0.019 + k);
		float d = y - p.y;
		float e = u - p.y - o.y;
		for (int j = 0; j < 4; j++) {
			float n = float(j);
			vec2 q = p - vec2(90.0 + 366.0 * n + 130.0 * k, 530.0 + 66.0 * k + 20.0 * sin(n * 2.0));
			float a = atan(q.x, -q.y);
			float r = 92.0 * (1.0 - 0.34 * abs(a)) * (0.30 + 0.70 * pow(abs(cos(a * 4.0)), 3.0));
			d = min(d, max(length(q) - r, abs(a) - 1.75) * 0.5);
			q += o;
			a = atan(q.x, -q.y);
			r = 92.0 * (1.0 - 0.34 * abs(a)) * (0.30 + 0.70 * pow(abs(cos(a * 4.0)), 3.0));
			e = min(e, max(length(q) - r, abs(a) - 1.75) * 0.5);
		}
		lay(d, e, mix(vec3(0.075, 0.25, 0.33), vec3(0.030, 0.125, 0.200), k), 13.0);
	}
	// two strings of cut paper that swing
	for (int i = 0; i < 2; i++) {
		float k = float(i);
		float w = 132.0;
		float n = floor((p.x + 50.0 * k) / w);
		float mid = (n + 0.5) * w - 50.0 * k;
		float y = 4.0 + 82.0 * (1.0 - k) + 52.0 * (1.0 - pow(abs(mid - 640.0) / 640.0, 2.0)) - 26.0;
		float sway = 0.085 * sin(t * 1.5 + n * 0.8 + k * 2.0);
		vec2 q = turn(p - vec2(mid, y), sway);
		vec2 u = turn(p + o * 1.1 - vec2(mid, y), sway);
		float h = mod(n + k * 2.0 + 30.0, 5.0);
		vec3 c = h < 0.5 ? PINK : (h < 1.5 ? GOLD : (h < 2.5 ? TEAL : (h < 3.5 ? vec3(0.50, 0.20, 0.72) : vec3(0.95, 0.36, 0.10))));
		float z = mod(n + 30.0, 3.0);
		lay(banner(q, z), banner(u, z), c * (1.0 + 0.9 * sway), 9.0);
		float line = abs(p.y - (4.0 + 82.0 * (1.0 - k) + 52.0 * (1.0 - pow(abs(p.x - 640.0) / 640.0, 2.0)) - 26.0)) - 1.6;
		lay(line, line + 9.0, vec3(0.95, 0.88, 0.75), 0.0);
	}
}

/// Marigolds and candles, in front of everything
void row(vec2 p) {
	float t = u_clock.x;
	vec2 o = vec2(-5.0, -8.0);
	for (int i = 0; i < 2; i++) {
		float k = float(i);
		for (int j = -1; j <= 1; j++) {
			float w = 118.0;
			float n = floor((p.x + 59.0 * k) / w) + float(j);
			float h = hash1(vec2(n, k + 2.0));
			vec2 c = vec2((n + 0.5) * w - 59.0 * k + 16.0 * (h - 0.5), 96.0 + 40.0 * k + 16.0 * h + 3.0 * sin(t * 1.3 + n * 1.7));
			float r = 62.0 + 14.0 * h;
			float a = t * 0.0 + h * 6.0 + 0.05 * sin(t * 1.1 + n);
			vec2 q = turn(p - c, a);
			vec2 u = turn(p + o - c, a);
			vec3 tone = mix(vec3(1.0, 0.52, 0.03), vec3(0.93, 0.28, 0.04), step(0.5, hash1(vec2(n, 9.0 + k))));
			lay(flower(q, r, 13.0), flower(u, r, 13.0), tone * 0.78, 12.0);
			lay(flower(turn(q, 0.24), r * 0.76, 12.0), flower(turn(u, 0.24), r * 0.76, 12.0), tone * 0.95, 7.0);
			lay(flower(turn(q, 0.5), r * 0.52, 10.0), flower(turn(u, 0.5), r * 0.52, 10.0), min(tone * 1.15, 1.0), 6.0);
			lay(flower(q, r * 0.27, 7.0), flower(u, r * 0.27, 7.0), vec3(1.0, 0.80, 0.25), 5.0);
		}
	}
}

void main() {
	float id = u_piece.x;
	vec2 p = (v_uv - 0.5) * u_piece.yz;
	g_px = 0.75 * u_pixel;
	g_c = vec3(0.0);
	g_a = 0.0;
	float fine = noise(p * 1.7 + id * 31.0) * 0.5 + noise(p * vec2(0.5, 3.1) + id * 9.0) * 0.5;
	if (id < 0.5) { p += vec2(640.0, 360.0); back(p); g_a = 1.0; }
	else if (id > 9.5) { p.y += u_piece.z * 0.5; row(vec2(p.x + 640.0, p.y)); }
	else if (u_piece.w > 0.5) {
		// the shadow that the whole piece throws on what lies behind
		gl_FragColor = vec4(0.03, 0.0, 0.05, 0.50 * smoothstep(13.0, -9.0, shape(id, p)));
		return;
	}
	else {
		vec2 o = vec2(-3.0, -5.0);
		vec2 s = vec2(abs(p.x), p.y);
		if (id < 1.5) {
			lay(coat(p), coat(p + o), BLACK, 0.0);
			// white shirt, ribs of paper, a sash
			float v = max(box2(p - vec2(0.0, -10.0), vec2(40.0 - 0.22 * (p.y + 60.0), 110.0), 6.0), -99.0);
			lay(v, v + 3.0, vec3(0.95, 0.92, 0.88), 5.0);
			for (int i = 0; i < 4; i++) { float y = -40.0 + 34.0 * float(i); vec2 q = vec2(s.x, p.y - y - 0.006 * s.x * s.x); float r = box2(q - vec2(54.0, 0.0), vec2(36.0 - 4.0 * float(i), 6.5), 6.0); lay(r, r + 3.0, BONE, 5.0); }
			float g = box2(p - vec2(0.0, 128.0), vec2(130.0, 20.0), 3.0); lay(g, g + 4.0, RED, 6.0);
			g = abs(s.x - 101.0 + 0.10 * abs(p.y)) - 3.0; lay(max(g, coat(p) + 7.0), 9.0, GOLD, 0.0);
			for (int i = 0; i < 4; i++) { float b = length(p - vec2(0.0, -30.0 + 36.0 * float(i))) - 5.0; lay(b, b + 3.0, GOLD, 4.0); }
			// bow tie
			vec2 q = vec2(s.x, p.y + 88.0); float w = max(box2(q - vec2(26.0, 0.0), vec2(26.0, 7.0 + 0.50 * q.x), 5.0), -99.0); lay(w * 0.9, w * 0.9 + 4.0, RED, 7.0);
			w = box2(q, vec2(8.0, 10.0), 4.0); lay(w, w + 3.0, vec3(0.66, 0.05, 0.10), 4.0);
		}
		else if (id < 2.5) {
			lay(shape(id, p), shape(id, p + o), BLACK, 0.0);
			float g = abs(s.x - 14.0) - 2.0; lay(max(g, shape(id, p) + 5.0), 9.0, GOLD, 0.0);
			for (int i = 0; i < 4; i++) { float b = flower(p - vec2(0.0, 8.0 + 30.0 * float(i)), 7.0, 6.0); lay(b, b + 2.0, GOLD, 3.0); }
		}
		else if (id < 3.5) {
			float m = stick(p, vec2(0.0, 100.0), vec2(0.0, 176.0), 6.0, 7.0); lay(m, m + 2.0, vec3(0.60, 0.33, 0.14), 0.0);
			vec2 e = p - vec2(0.0, 216.0);
			m = egg(e, vec2(39.0, 50.0)); lay(m, egg(e + o, vec2(39.0, 50.0)), RED, 4.0);
			lay(max(m + 3.0, abs(e.y) - 15.0), 9.0, GOLD, 0.0);
			lay(max(m + 3.0, abs(e.y - 7.0 * (abs(fract(e.x / 17.0) - 0.5) * 4.0 - 1.0)) - 3.2), 9.0, TEAL, 0.0);
			lay(max(m + 3.0, abs(abs(e.y) - 24.0) - 2.2), 9.0, vec3(0.98, 0.93, 0.84), 0.0);
			m = stick(p, vec2(0.0, 0.0), vec2(0.0, 92.0), 23.0, 27.0); lay(m, stick(p + o, vec2(0.0, 0.0), vec2(0.0, 92.0), 23.0, 27.0), BLACK, 6.0);
			m = box2(p - vec2(0.0, 100.0), vec2(29.0, 10.0), 4.0); lay(m, m + 3.0, vec3(0.95, 0.92, 0.88), 5.0);
			m = box2(p - vec2(0.0, 124.0), vec2(21.0, 17.0), 9.0); lay(m, m + 3.0, BONE, 5.0);
			for (int i = 0; i < 4; i++) { float b = stick(p, vec2(-15.0 + 10.0 * float(i), 126.0), vec2(-15.0 + 10.0 * float(i), 142.0), 4.6, 4.2); lay(b, b + 2.5, BONE * 1.02, 4.0); }
		}
		else if (id < 4.5) {
			lay(jawline(p), jawline(p + o), BONE * 0.95, 0.0);
			float b = flower(p - vec2(0.0, 40.0), 9.0, 6.0); lay(b, 9.0, PINK, 0.0);
			b = length(vec2(s.x - 20.0 - 0.0, p.y - 36.0 + 0.012 * s.x * s.x)) - 3.4; lay(b, 9.0, TEAL, 0.0);
			b = length(vec2(s.x - 33.0, p.y - 27.0)) - 2.8; lay(b, 9.0, GOLD, 0.0);
		}
		else if (id < 5.5) {
			lay(skull(p), skull(p + o), BONE, 0.0);
			// flowers round the eyes
			vec2 e = vec2(s.x - 45.0, p.y + 2.0);
			lay(flower(e, 39.0, 11.0), flower(vec2(abs(p.x + o.x) - 45.0, p.y + 2.0 + o.y), 39.0, 11.0), p.x < 0.0 ? PINK : vec3(0.98, 0.45, 0.08), 6.0);
			lay(flower(e, 31.0, 11.0), 9.0, p.x < 0.0 ? vec3(1.0, 0.60, 0.75) : GOLD, 0.0);
			lay(length(e) - 24.0, length(vec2(abs(p.x + o.x) - 45.0, p.y + 2.0 + o.y)) - 24.0, vec3(0.09, 0.04, 0.12), 0.0);
			vec2 g = vec2(p.x - sign(p.x) * 45.0 - u_piece.w * 0.0 - 5.0 * sin(u_clock.x * 0.7), p.y + 1.0);
			float open = u_clock.y;
			float ball = max(length(g) - 12.0, abs(g.y) - 12.5 * open);
			lay(ball, ball + 3.0, vec3(1.0, 0.90, 0.55), 0.0);
			lay(max(length(g) - 5.5, abs(g.y) - 12.5 * open), 9.0, BLACK, 0.0);
			lay(max(length(g - vec2(-2.5, -3.0)) - 2.0, abs(g.y) - 12.5 * open), 9.0, vec3(1.0), 0.0);
			// nose: a heart upside down
			vec2 n = vec2(s.x, p.y - 42.0);
			float h = max(stick(n, vec2(5.5, 4.0), vec2(1.0, -13.0), 7.0, 1.5), -99.0); lay(h, h + 3.0, BLACK, 0.0);
			// painted vines
			vec2 f = vec2(s.x, p.y + 78.0);
			h = flower(f, 17.0, 8.0); lay(h, flower(vec2(abs(p.x + o.x), p.y + 78.0 + o.y), 17.0, 8.0), RED, 5.0);
			h = length(f) - 6.0; lay(h, h + 2.0, GOLD, 3.0);
			h = abs(length(vec2(s.x - 42.0, p.y + 62.0)) - 15.0) - 2.2; lay(max(h, -(p.y + 62.0 - 6.0 + s.x * 0.0) - 20.0), 9.0, TEAL, 0.0);
			h = length(vec2(s.x - 42.0, p.y + 62.0)) - 4.5; lay(h, 9.0, PINK, 0.0);
			h = flower(vec2(s.x - 76.0, p.y - 46.0), 11.0, 6.0); lay(h, h + 2.0, TEAL, 3.0);
			h = length(vec2(s.x - 76.0, p.y - 46.0)) - 3.8; lay(h, 9.0, GOLD, 0.0);
			for (int i = 0; i < 3; i++) { h = length(vec2(s.x - 84.0 - 4.0 * float(i) * (1.0 - float(i) * 0.4), p.y + 50.0 - 17.0 * float(i))) - 3.4; lay(h, 9.0, i == 1 ? GOLD : RED, 0.0); }
		}
		else if (id < 6.5) {
			float more = 10.5 * (1.0 - 0.3 * u_mouth.w);
			lay(lips(p, more), lips(p + o, more), RED, 0.0);
			float d = lips(p, 0.0);
			float u = lips(p + o * 1.4, 0.0);
			if (d < 2.0) {
				vec3 was = g_c;
				g_c = vec3(0.16, 0.02, 0.06);
				float g = egg(p - vec2(0.0, (1.0 - u_mouth2.y) * 30.0 * u_mouth.x + 9.0), vec2(30.0 * (1.0 - 0.4 * u_mouth.z), 8.0 + 17.0 * u_mouth.x)); lay(g, egg(p + o - vec2(0.0, (1.0 - u_mouth2.y) * 30.0 * u_mouth.x + 9.0), vec2(30.0, 8.0 + 17.0 * u_mouth.x)), vec3(0.96, 0.36, 0.45), 4.0);
				// teeth of paper: one row on top, that comes down for F and V
				float top = -(1.0 + 42.0 * u_mouth.x + 11.0 * u_mouth.z);
				float y = p.y - top - 9.0 - 4.0 * u_mouth2.x;
				float q = (fract(p.x / 13.0 + 0.5) - 0.5) * 13.0;
				g = box2(vec2(q, y), vec2(5.9, 11.0), 3.0); lay(g, box2(vec2(q, y - 4.0), vec2(6.4, 11.0), 3.0), vec3(0.99, 0.97, 0.90), 5.0);
				g_c *= 1.0 - 0.60 * smoothstep(-9.0, 2.0, u) * smoothstep(0.0, 6.0, u - d + 3.0);
				g_c = mix(was, g_c, smoothstep(g_px, -g_px, d));
			}
			g_c += 0.16 * smoothstep(3.0, 0.0, abs(d - 5.5 - 0.0)) * smoothstep(0.0, -30.0, p.y * 3.0 + 6.0) * step(0.5, d);
		}
		else if (id < 7.5) {
			lay(crown(p), crown(p + o), vec3(0.135, 0.085, 0.175), 0.0);
			float h = max(abs(p.y - 2.0 + 0.0011 * p.x * p.x) - 10.0, crown(p) + 0.0); lay(h, h + 3.0, RED, 4.0);
			h = flower(p - vec2(0.0, -48.0), 20.0, 8.0); lay(h, h + 3.0, GOLD, 4.0);
			h = length(p - vec2(0.0, -48.0)) - 7.0; lay(h, h + 2.0, PINK, 3.0);
			h = length(vec2(s.x - 36.0, p.y + 46.0)) - 5.0; lay(h, h + 2.0, TEAL, 3.0);
			lay(brim(p), brim(p + o * 1.5), BLACK * 1.5, 8.0);
			h = abs(brim(p) + 7.0) - 1.8; lay(h, 9.0, GOLD, 0.0);
			vec2 q = vec2(p.x, p.y + 0.0011 * p.x * p.x - 26.0);
			float z = (fract(p.x / 34.0) - 0.5) * 34.0; h = flower(vec2(z, q.y - 2.0), 6.5, 6.0); lay(max(h, brim(p) + 11.0), 9.0, PINK, 0.0);
			// three roses at the side
			for (int i = 0; i < 3; i++) { float k = float(i); vec2 c = vec2(-92.0 + 35.0 * k, 4.0 - 15.0 * mod(k, 2.0)); float r = 25.0 - 3.0 * k; vec3 t = k < 0.5 ? RED : (k < 1.5 ? GOLD : PINK); h = flower(p - c, r, 7.0); lay(h, flower(p + o - c, r, 7.0), t * 0.85, 6.0); h = flower(turn(p - c, 0.5), r * 0.66, 6.0); lay(h, h + 3.0, t, 4.0); h = length(p - c) - r * 0.25; lay(h, h + 2.0, t * 0.6, 2.0); }
		}
		else { lay(shape(8.0, p), shape(8.0, p + o), BLACK, 0.0); }
	}
	// the grain of the paper, and the warm light of candles from below
	g_c *= 0.90 + 0.20 * fine;
	gl_FragColor = vec4(g_c, g_a);
}
