// Six eggs in a carton, in a kitchen. Everything in the picture is worked out here, there are no models or pictures.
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

#define KEY vec3(-2.6, 2.9, 2.6)
#define NEAR 0.5
#define FAR 7.0
#define GAP 0.60

vec4 g_m;
vec4 g_n;
float g_nr;
void pick(float x) {
	float k = clamp(floor(x / GAP + 3.0), 0.0, 5.0);
	g_nr = k;
	g_m = k < 0.5 ? u_mouth[0] : (k < 1.5 ? u_mouth[1] : (k < 2.5 ? u_mouth[2] : (k < 3.5 ? u_mouth[3] : (k < 4.5 ? u_mouth[4] : u_mouth[5]))));
	g_n = k < 0.5 ? u_mouth2[0] : (k < 1.5 ? u_mouth2[1] : (k < 2.5 ? u_mouth2[2] : (k < 3.5 ? u_mouth2[3] : (k < 4.5 ? u_mouth2[4] : u_mouth2[5]))));
}
/// From the world to an egg
vec3 shell(vec3 p) {
	p -= vec3((g_nr - 2.5) * GAP, 0.16, 0.0);
	p.xy = turn(p.xy, 0.10 * sin(g_nr * 2.4) + 0.35 * g_n.z);
	p.y -= 0.22 + 0.055 * g_m.x;
	p.xz = turn(p.xz, g_n.z);
	p.yz = turn(p.yz, g_n.w * 0.8);
	return p;
}

// 1 table 2 egg 3 carton 4 lips 5 inside 6 teeth 7 tongue 8 eye 10 lids
vec2 map(vec3 p) {
	vec2 r = vec2(p.y, 1.0);
	float far = box3(p - vec3(0.0, 0.32, 0.0), vec3(1.95, 0.44, 0.40), 0.0);
	if (far > 0.25) return near2(r, vec2(far, 3.0));
	pick(p.x);
	vec3 q = shell(p);
	vec3 w = q * vec3(1.0 + 0.42 * q.y, 1.0, 1.0 + 0.42 * q.y);
	float d = egg(w, vec3(0.245, 0.325, 0.245)) * 0.86;
	float cup = d;
	// the carton: a tray with a cup for each egg
	vec3 c = p - vec3(0.0, 0.10, 0.0);
	float x = (fract(p.x / GAP + 3.0) - 0.5) * GAP;
	float lip = 0.115 - 0.045 * smoothstep(0.10, 0.24, abs(x));
	float tray = box3(c, vec3(1.86, 0.115, 0.315), 0.03);
	tray = max(tray, c.y - lip);
	tray = max(tray, 0.022 - cup);
	tray = max(tray, 0.040 - length(vec2(abs(x) - GAP * 0.5, c.z - 0.33)) );
	r = near2(r, vec2(tray * 0.75, 3.0));
	const float S = 1.75;
	vec2 m = vec2(9.0, 4.0);
	d = mouth((q - vec3(0.0, -0.072, 0.243)) * S, d * S, g_m, g_n.xy, 0.185, 0.80, 0.95, m) / S;
	r = near2(r, vec2(m.x / S, m.y));
	vec3 e = vec3(abs(q.x) - 0.078, q.y - 0.085, q.z - 0.190);
	r = near2(r, vec2(length(e) - 0.066, 8.0));
	e.yz = turn(e.yz, 1.45 * (g_nr > 4.5 ? min(u_clock.y * 1.1, 1.0) : u_clock.y) - 0.30 - 0.12 * sin(g_nr * 3.0));
	r = near2(r, vec2(max(length(e) - 0.073, -e.y), 10.0));
	r = near2(r, vec2(d, 2.0));
	// the next egg may be nearer than this one
	r.x = min(r.x, max(GAP * 0.5 - abs(x), 0.0) + 0.045);
	return r;
}

vec3 room(vec3 rd, vec2 uv) {
	vec3 h = u_from + rd * ((-2.6 - u_from.z) / min(rd.z, -0.05));
	vec2 p = h.xy;
	// tiles, out of focus
	vec3 c = mix(vec3(0.34, 0.42, 0.40), vec3(0.46, 0.50, 0.44), smoothstep(-0.5, 1.8, p.y));
	vec2 g = abs(fract(p * vec2(2.2, 2.2)) - 0.5);
	c *= 0.90 + 0.10 * smoothstep(0.49, 0.43, max(g.x, g.y));
	// the window with the morning
	vec2 w = p - vec2(-1.35, 1.30);
	float d = max(abs(w.x) - 0.95, abs(w.y) - 0.85);
	vec3 s = mix(vec3(1.9, 1.35, 0.80), vec3(0.75, 1.10, 1.45), smoothstep(-0.5, 0.7, w.y));
	s += vec3(2.4, 1.5, 0.7) * exp(-length(w - vec2(0.30, -0.15)) * 3.2);
	s = mix(s, vec3(0.34, 0.55, 0.20), smoothstep(0.10, -0.06, w.y + 0.52 + 0.12 * sin(w.x * 3.0 + 1.0)));
	s = mix(s, vec3(0.85, 0.78, 0.66), smoothstep(0.065, 0.03, min(abs(w.x), abs(w.y - 0.05))));
	c = mix(c, s, smoothstep(0.04, -0.04, d));
	c = mix(c, vec3(0.90, 0.82, 0.70), smoothstep(0.06, 0.03, abs(d - 0.05)));
	c += vec3(1.0, 0.72, 0.40) * 0.30 * exp(-max(d, 0.0) * 1.6);
	// curtains
	float cu = smoothstep(0.05, -0.05, abs(abs(w.x + 0.0) - 1.02) - 0.20 - 0.05 * w.y * w.y) * step(abs(w.y), 1.15);
	c = mix(c, mix(vec3(0.85, 0.24, 0.16), vec3(1.15, 0.55, 0.34), 0.5 + 0.5 * sin(w.x * 42.0)), cu * 0.94);
	// a shelf with jars and a plant
	vec2 f = p - vec2(1.75, 1.15);
	c = mix(c, vec3(0.36, 0.19, 0.09), smoothstep(0.03, -0.01, max(abs(f.x) - 1.1, abs(f.y) - 0.045)));
	for (int i = 0; i < 4; i++) {
		float k = float(i);
		vec2 o = f - vec2(-0.78 + 0.50 * k, 0.045);
		float tall = 0.34 + 0.16 * hash1(vec2(k, 4.0));
		float jar = max(abs(o.x) - 0.15 + 0.03 * smoothstep(tall * 0.75, tall, o.y), max(o.y - tall, -o.y));
		vec3 j = k < 0.5 ? vec3(0.95, 0.60, 0.16) : (k < 1.5 ? vec3(0.20, 0.52, 0.58) : (k < 2.5 ? vec3(0.90, 0.86, 0.76) : vec3(0.78, 0.26, 0.20)));
		c = mix(c, j * (0.55 + 0.55 * smoothstep(0.16, -0.14, o.x)), smoothstep(0.03, -0.02, jar));
	}
	return pow(c, vec3(1.35)) * 0.55;
}

float fade(float t) { return 1.0; }

vec3 lit(float id, vec3 hit, vec3 n, vec3 rd, vec3 l, float sh, float ao) {
	pick(hit.x);
	vec3 q = shell(hit);
	vec3 b = vec3(0.5);
	float gloss = 0.10;
	float tight = 22.0;
	if (id < 1.5) { b = mix(vec3(0.42, 0.21, 0.095), vec3(0.62, 0.35, 0.17), noise(vec2(hit.x * 1.6, hit.z * 26.0) + noise(hit.xz * 3.0))) * (1.0 - 0.5 * smoothstep(0.012, 0.0, abs(fract(hit.z * 2.1) - 0.5))); gloss = 0.35; tight = 60.0; }
	else if (id < 2.5) {
		float k = g_nr;
		b = k < 0.5 ? vec3(0.95, 0.90, 0.82) : (k < 1.5 ? vec3(0.74, 0.43, 0.25) : (k < 2.5 ? vec3(0.93, 0.79, 0.60) : (k < 3.5 ? vec3(0.62, 0.34, 0.19) : (k < 4.5 ? vec3(0.66, 0.80, 0.80) : vec3(0.97, 0.91, 0.80)))));
		float sp = smoothstep(0.70, 0.78, noise(q.xy * 34.0 + q.z * 21.0 + k * 9.0));
		b = mix(b, b * 0.62, sp * (k > 1.5 && k < 2.5 || k > 3.5 && k < 4.5 ? 0.85 : 0.12));
		b = mix(b, vec3(1.0, 0.42, 0.34), 0.38 * smoothstep(0.085, 0.02, length(vec2(abs(q.x) - 0.145, q.y + 0.005))) * step(0.0, q.z));
		b *= 0.96 + 0.08 * noise(q.xy * 120.0);
		// the fifth one breaks
		if (k > 3.5 && k < 4.5) {
			float a = atan(q.x, q.z);
			float zig = 0.205 + 0.030 * (abs(fract(a * 2.6) - 0.5) * 4.0 - 1.0) + 0.012 * sin(a * 23.0);
			float on = smoothstep(0.0, 0.1, u_clock.z * 1.7 - abs(a + 0.25) * 0.75);
			b = mix(b, vec3(0.05, 0.03, 0.03), on * smoothstep(0.0075, 0.0035, abs(q.y - zig)));
			b = mix(b, vec3(0.05, 0.03, 0.03), on * smoothstep(0.006, 0.002, abs(q.x - 0.06 - 0.25 * (q.y - 0.2) + 0.012 * sin(q.y * 90.0))) * step(0.2, q.y) * step(q.y, 0.2 + 0.09 * u_clock.z));
		}
		gloss = 0.22;
	}
	else if (id < 3.5) { b = vec3(0.46, 0.47, 0.52) * (0.72 + 0.50 * cloud(hit.xy * 24.0 + hit.z * 17.0)) * (0.9 + 0.2 * noise(hit.xy * 9.0 + hit.z * 7.0)); gloss = 0.0; }
	else if (id < 4.5) { b = vec3(0.86, 0.26, 0.22); gloss = 0.5; }
	else if (id < 5.5) { b = vec3(0.16, 0.020, 0.025); gloss = 0.0; }
	else if (id < 6.5) { b = vec3(0.97, 0.95, 0.88); gloss = 0.5; }
	else if (id < 7.5) { b = vec3(0.88, 0.24, 0.26); gloss = 0.4; }
	else if (id < 8.5) { b = vec3(0.97); gloss = 0.0; }
	else b = (g_nr < 0.5 ? vec3(0.80, 0.70, 0.60) : (g_nr < 1.5 ? vec3(0.60, 0.33, 0.18) : (g_nr < 2.5 ? vec3(0.78, 0.60, 0.42) : (g_nr < 3.5 ? vec3(0.50, 0.26, 0.14) : (g_nr < 4.5 ? vec3(0.50, 0.66, 0.67) : vec3(0.84, 0.74, 0.62))))));
	vec3 warm = vec3(1.0, 0.80, 0.54) * 1.85;
	vec3 light = warm * max((dot(n, l) + 0.10) / 1.10, 0.0) * (0.06 + 0.94 * sh);
	light += vec3(0.42, 0.52, 0.72) * 0.34 * ao * (0.70 + 0.30 * n.y);
	light += vec3(0.60, 0.34, 0.18) * 0.55 * ao * max(-n.y, 0.0);
	light += vec3(0.45, 0.40, 0.36) * 0.30 * ao * max(n.z, 0.0);
	vec3 c = b * light;
	vec3 h = normalize(l - rd);
	c += warm * gloss * sh * pow(max(dot(n, h), 0.0), tight);
	c += vec3(1.0, 0.80, 0.55) * pow(1.0 - max(dot(n, -rd), 0.0), 3.5) * 0.40 * ao * (id > 1.5 ? 1.0 : 0.45);
	if (id > 7.5 && id < 8.5) {
		vec3 e = normalize(vec3(abs(q.x) - 0.078, q.y - 0.085, q.z - 0.190));
		float look = clamp((u_clock.w - g_nr) * 0.28, -0.42, 0.42) - g_n.z * 0.6;
		vec3 g = normalize(vec3(sign(q.x) * look - 0.06, 0.0, 0.95));
		float r = length(e - g);
		c = mix(vec3(0.006), b * light, smoothstep(0.50, 0.54, r));
		c += vec3(2.0) * smoothstep(0.20, 0.14, length(e - normalize(g + vec3(-sign(q.x) * 0.20, 0.24, 0.0))));
	}
	return c;
}

vec3 front(vec3 c, vec2 uv, float t, vec3 fw, vec3 rt, vec3 up) {
	return c + vec3(1.0, 0.70, 0.38) * 0.10 * exp(-1.1 * length(uv - vec2(-1.5, 1.0)));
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
