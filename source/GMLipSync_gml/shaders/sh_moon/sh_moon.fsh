// The moon with a face, over a small town. Everything in the picture is worked out here, there are no models or pictures.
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

#define KEY vec3(-3.2, 2.4, 4.4)
#define NEAR 2.0
#define FAR 7.0

vec3 head(vec3 p) {
	p -= u_place;
	p.xz = turn(p.xz, u_mouth2[0].z);
	p.yz = turn(p.yz, u_mouth2[0].w * 0.6);
	return p;
}

float crater(vec3 p, vec3 at, float r) {
	float d = length(p - normalize(at)) / r;
	return d > 1.6 ? 0.0 : r * (0.16 * exp(-pow((d - 1.0) * 4.5, 2.0)) - 0.22 * smoothstep(1.0, 0.35, d));
}

// 2 moon 4 lips 5 inside 6 teeth 7 tongue 8 eye 10 lids
vec2 map(vec3 p) {
	vec3 q = head(p);
	float far = length(q) - 1.35;
	if (far > 0.3) return vec2(far, 2.0);
	float jaw = u_mouth[0].x;
	float d = length(q) - 1.0;
	vec3 a = vec3(abs(q.x), q.yz);
	// cheeks, brows, nose, chin
	float wide = max(u_mouth[0].y, 0.0);
	d = melt(d, egg(a - vec3(0.46 + 0.03 * wide, -0.13 + 0.05 * wide, 0.74), vec3(0.27, 0.23, 0.24)), 0.16);
	d = melt(d, stick(a, vec3(0.13, 0.43 + u_clock.z, 0.90), vec3(0.50, 0.47 + u_clock.z * 1.4, 0.72), 0.075), 0.14);
	d = melt(d, stick(q, vec3(0.0, 0.30, 0.95), vec3(0.0, -0.06, 1.09), 0.062), 0.14);
	d = melt(d, egg(q - vec3(0.0, -0.08, 1.07), vec3(0.125, 0.105, 0.125)), 0.07);
	d = melt(d, egg(a - vec3(0.095, -0.10, 1.00), vec3(0.075, 0.062, 0.085)), 0.05);
	d = melt(d, egg(q - vec3(0.0, -0.74 - 0.10 * jaw, 0.62), vec3(0.27, 0.19, 0.24)), 0.18);
	d -= crater(q, vec3(-0.50, 0.95, 0.52), 0.17) + crater(q, vec3(0.28, 1.0, 0.42), 0.12) + crater(q, vec3(0.93, 0.28, 0.45), 0.15) + crater(q, vec3(-0.95, -0.20, 0.40), 0.19) + crater(q, vec3(0.72, -0.72, 0.42), 0.13) + crater(q, vec3(-0.55, -0.85, 0.45), 0.10) + crater(q, vec3(0.05, 0.86, 0.72), 0.07);
	d -= 0.014 * (cloud(q.xy * 5.0 + q.z * 3.0) - 0.5) + 0.0035 * noise(q.xy * 60.0);
	// eyes
	vec3 e = a - vec3(0.305, 0.235, 0.790);
	d = max(d, 0.150 - length(e - vec3(0.0, 0.0, 0.06)));
	vec2 r = vec2(length(e) - 0.152, 8.0);
	vec3 lid = e;
	lid.yz = turn(lid.yz, 1.45 * u_clock.y - 0.55);
	r = near2(r, vec2(max(length(lid) - 0.168, -lid.y), 10.0));
	lid = e;
	lid.yz = turn(lid.yz, -0.45);
	r = near2(r, vec2(max(length(lid) - 0.166, lid.y + 0.05), 10.0));
	vec3 m = q - vec3(0.0, -0.405, 0.925);
	m.yz = turn(m.yz, 0.30);
	vec2 o = vec2(9.0, 4.0);
	d = mouth(m, d, u_mouth[0], u_mouth2[0].xy, 0.245, 0.60, 1.45, o);
	r = near2(r, o);
	return near2(r, vec2(d * 0.85, 2.0));
}

vec3 sky(vec2 p) {
	vec3 c = mix(vec3(0.085, 0.060, 0.155), vec3(0.010, 0.022, 0.080), smoothstep(-1.0, 1.2, p.y));
	vec2 s = p * 7.0;
	for (int i = 0; i < 2; i++) {
		vec2 g = floor(s);
		float h = hash1(g + float(i) * 9.0);
		vec2 o = fract(s) - 0.5 - 0.6 * (vec2(hash1(g + 3.0), hash1(g + 5.0)) - 0.5);
		float w = 0.035 + 0.05 * hash1(g + 7.0);
		float tw = 0.6 + 0.4 * sin(u_clock.x * (1.0 + 2.0 * h) + h * 60.0);
		if (h > 0.72) c += mix(vec3(0.7, 0.8, 1.2), vec3(1.2, 1.0, 0.7), hash1(g + 1.0)) * tw * (smoothstep(w, 0.0, length(o)) + 0.25 * smoothstep(0.010, 0.0, min(abs(o.x), abs(o.y))) * smoothstep(w * 4.0, 0.0, length(o)));
		s = s * 1.9 + 3.3;
	}
	return c;
}

vec3 room(vec3 rd, vec2 uv) {
	vec3 c = sky(uv);
	// its glow in the air
	vec3 m = u_place - u_from;
	float d = length(cross(rd, m));
	c += vec3(1.0, 0.80, 0.48) * (0.42 * exp(-max(d - 1.0, 0.0) * 4.2) + 0.13 * exp(-max(d - 1.0, 0.0) * 1.1));
	return c;
}

float fade(float t) { return 1.0; }

vec3 lit(float id, vec3 hit, vec3 n, vec3 rd, vec3 l, float sh, float ao) {
	vec3 q = head(hit);
	float mare = smoothstep(0.46, 0.66, cloud(q.xy * 2.6 + vec2(3.0, 7.0) + q.z));
	vec3 b = mix(vec3(0.98, 0.86, 0.60), vec3(0.70, 0.58, 0.44), mare * 0.75) * (0.84 + 0.28 * noise(q.xy * 26.0));
	b = mix(b, vec3(1.0, 0.52, 0.36), 0.42 * smoothstep(0.30, 0.05, length(vec3(abs(q.x) - 0.50, q.y + 0.12, q.z - 0.88))));
	float gloss = 0.06;
	if (id > 3.5) { b = vec3(0.80, 0.44, 0.31); gloss = 0.22; }
	if (id > 4.5) { b = vec3(0.15, 0.025, 0.035); gloss = 0.0; }
	if (id > 5.5) { b = vec3(0.98, 0.95, 0.86); gloss = 0.5; }
	if (id > 6.5) { b = vec3(0.86, 0.25, 0.27); gloss = 0.4; }
	if (id > 7.5) { b = vec3(0.96, 0.95, 0.92); gloss = 0.0; }
	if (id > 9.5) { b = vec3(0.90, 0.72, 0.50); gloss = 0.08; }
	vec3 warm = vec3(1.0, 0.85, 0.58) * 1.35;
	float fall = max(dot(n, l) * 0.94 + 0.06, 0.0);
	vec3 light = warm * fall * (0.12 + 0.88 * sh);
	light += vec3(0.26, 0.30, 0.62) * ao * max(dot(n, normalize(vec3(0.9, -0.2, 0.3))) * 0.7 + 0.3, 0.0) * 0.95;
	light += vec3(0.30, 0.22, 0.16) * ao;
	vec3 c = b * light;
	c += warm * gloss * sh * pow(max(dot(n, normalize(l - rd)), 0.0), 34.0);
	c += vec3(1.0, 0.72, 0.38) * pow(1.0 - max(dot(n, -rd), 0.0), 3.0) * 0.55;
	if (id > 7.5 && id < 8.5) {
		vec3 e = normalize(vec3(abs(q.x) - 0.305, q.y - 0.235, q.z - 0.790));
		vec3 g = normalize(vec3(-sign(q.x) * u_clock.w, -0.10, 0.95));
		float r = length(e - g);
		vec3 i = mix(vec3(0.16, 0.34, 0.66), vec3(0.34, 0.66, 0.95), smoothstep(0.24, 0.44, r)) * (0.85 + 0.3 * sin(atan(e.y - g.y, e.x - g.x) * 26.0));
		vec3 k = mix(vec3(0.004), i * light, smoothstep(0.20, 0.23, r));
		c = mix(k, c, smoothstep(0.45, 0.49, r));
		c += vec3(2.2) * smoothstep(0.13, 0.09, length(e - normalize(vec3(-sign(q.x) * (u_clock.w + 0.18), 0.16, 0.9))));
	}
	return c;
}

/// Clouds that pass, and a small town at night
vec3 front(vec3 c, vec2 uv, float t, vec3 fw, vec3 rt, vec3 up) {
	float glow = exp(-length((uv - vec2(0.0, 0.05)) * vec2(0.75, 1.0)) * 1.3);
	for (int i = 0; i < 2; i++) {
		float k = float(i);
		vec2 p = vec2(uv.x * (0.75 - 0.15 * k) + u_clock.x * (0.030 + 0.020 * k) + 9.0 * k, uv.y * (1.9 - 0.4 * k) + 4.0 * k);
		float f = cloud(p * 1.5);
		float top = -0.42 - 0.20 * k;
		float a = smoothstep(0.34, 0.66, f + 0.40 * (1.0 - smoothstep(top - 0.35, top + 0.32, uv.y)) - 0.17);
		a *= 1.0 - smoothstep(top + 0.10, top + 0.50, uv.y);
		float light = smoothstep(-0.10, 0.16, f - cloud(p * 1.5 + vec2(0.0, 0.16)) + 0.03);
		vec3 b = mix(vec3(0.075, 0.075, 0.17), vec3(0.62, 0.50, 0.46), light * (0.25 + 1.1 * glow)) * (1.0 - 0.25 * k);
		c = mix(c, b, clamp(a, 0.0, 1.0) * 0.93);
	}
	// roofs
	for (int i = 0; i < 2; i++) {
		float k = float(i);
		float w = 0.30 - 0.06 * (1.0 - k);
		float x = uv.x / w + 0.35 * k + 20.0;
		float n = floor(x);
		float h = hash1(vec2(n, 3.0 + k));
		vec2 f = vec2((fract(x) - 0.5) * w, uv.y + 1.0);
		float wall = 0.13 + 0.13 * h - 0.05 * k;
		float roof = wall + 0.13 * (0.6 + h) * (1.0 - abs(f.x) / (w * 0.5));
		float top = roof;
		if (abs(f.x - w * 0.22) < 0.014) top = max(top, wall + 0.14 * (0.6 + h));
		float a = smoothstep(0.004, -0.004, f.y - top);
		vec3 b = mix(vec3(0.030, 0.030, 0.075), vec3(0.016, 0.017, 0.046), k);
		b += vec3(0.40, 0.32, 0.26) * smoothstep(0.016, 0.0, abs(f.y - roof)) * glow * (1.0 - 0.3 * k) * 0.8;
		vec2 g = vec2(abs(f.x) - w * 0.16, f.y - wall * 0.62);
		float win = max(abs(g.x) - 0.020, abs(g.y) - 0.026);
		float on = step(0.35, hash1(vec2(n * 2.0 + step(0.0, f.x), 7.0 + k)));
		b = mix(b, vec3(1.7, 0.95, 0.34) * (0.35 + 0.65 * on) * (on > 0.5 ? 1.0 : 0.10), smoothstep(0.003, -0.002, win) * step(0.003, abs(g.x)) * step(0.003, abs(g.y)));
		c = mix(c, b, a);
		c += vec3(1.0, 0.55, 0.18) * 0.10 * on * exp(-max(win, 0.0) * 28.0);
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
