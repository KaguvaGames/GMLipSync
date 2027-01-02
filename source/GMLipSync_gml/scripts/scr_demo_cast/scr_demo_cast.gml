// More characters that talk: a goldfish, the moon, six eggs, and a 2D skeleton of paper. They get the same numbers of GMLipSync as the
// puppets of the radio; what each does with them is in demo_face and in the shaders. Keys 1 to 4 and the buttons change the character.

/// _kind: 0 fish, 1 moon, 2 eggs, 3 paper
function DemoCast(_kind = 0) constructor {
	static finish = function() {
		audio_stop_all();
		if (surface_exists(picture)) surface_free(picture);
	};

	static show = function(_nr) {
		static _files = [["fish_1", "fish_2"], ["moon_1", "moon_2"], ["egg_1", "egg_2", "egg_3", "egg_4", "egg_5", "egg_6"], ["bones_1", "bones_2"]];
		static _gap = [0.22, 0.45, 0.16, 0.25];
		static _shader = [sh_fish, sh_moon, sh_eggs, sh_bones];
		audio_stop_all();
		kind = _nr;
		shader = _shader[kind];
		lines = [];
		heads = [];
		total = 0;
		var i, _t, _n = kind == 2 ? 6 : 1, _names = ["u_size", "u_clock", "u_from", "u_at", "u_zoom", "u_place", "u_mouth", "u_mouth2", "u_piece", "u_pixel"];
		for (i = 0; i < array_length(_files[kind]); i++) {
			_t = demo_track(_files[kind][i]);
			if (_t == undefined) continue;
			array_push(lines, { file: _files[kind][i], who: i mod _n, start: total, seconds: lipsync_length(_t), track: _t });
			total += lipsync_length(_t) + _gap[kind] * (kind == 2 && i == 4 ? 4 : 1);
		}
		total += 0.9;
		for (i = 0; i < _n; i++) array_push(heads, { w: array_create(15, 0), open: 0, talk: 0, turning: 0, nod: 0 });
		for (i = 0; i < array_length(_names); i++) uniforms[$ _names[i]] = shader_get_uniform(shader, _names[i]);
		at = -0.35;
		clock = 4;
		line = -1;
		sound = -1;
		blink = 1.1;
		eyes = 1;
		look = 0;
	};

	uniforms = {};
	picture = -1;
	sharp = obj_demo.clip != "" ? 1.5 : 0;
	show(_kind);

	static step = function(_dt) {
		var i, _l, _h, _t, _place, _now = -1, _v;
		clock += _dt;
		at += _dt;
		if (at > total) {
			at = -0.35;
			line = -1;
		}
		for (i = 0; i < array_length(lines); i++) if (at >= lines[i].start && at < lines[i].start + lines[i].seconds) _now = i;
		if (_now >= 0 && _now != line) {
			line = _now;
			sound = demo_play(lines[line].file);
		}
		_place = demo_place(sound);
		if (_now >= 0 && _place >= 0) at = lerp(at, lines[_now].start + _place, abs(lines[_now].start + _place - at) > 0.12 ? 1 : 0.1);
		for (i = 0; i < array_length(heads); i++) {
			_h = heads[i];
			_l = _now >= 0 && lines[_now].who == i ? lines[_now] : undefined;
			_t = _l == undefined ? 0 : at - _l.start;
			_h.w = _l == undefined ? array_create(15, 0) : lipsync_weights(_l.track, _t);
			_h.open = _l == undefined ? 0 : lipsync_opening(_l.track, _t);
			_h.talk = lerp(_h.talk, _l == undefined ? 0 : 1, 1 - power(0.01, _dt));
			_h.nod = lerp(_h.nod, -0.16 * _h.open * _h.talk + 0.035 * sin(clock * 2.1 + i * 2), 1 - power(0.0006, _dt));
			// who listens looks at the one who talks
			_v = kind == 2 && line >= 0 && lines[line].who != i ? clamp((lines[line].who - i) * 0.16, -0.40, 0.40) : 0;
			_h.turning = lerp(_h.turning, _v + (0.07 + 0.05 * _h.talk) * sin(clock * 1.3 + i * 3), 1 - power(0.02, _dt));
		}
		if (line >= 0) look = lerp(look, lines[line].who, 1 - power(0.003, _dt));
		blink -= _dt;
		if (blink < 0) blink = 1.3 + 2 * frac(sin(clock * 91.7) * 43.7 + 7);
		eyes = blink < 0.15 ? abs(blink / 0.075 - 1) : 1;
		for (i = 0; i < 4; i++) if (keyboard_check_pressed(ord("1") + i)) show(i);
	};

	static paint = function(_w, _h) {
		if (surface_exists(picture) && (surface_get_width(picture) != _w || surface_get_height(picture) != _h)) surface_free(picture);
		if (!surface_exists(picture)) picture = surface_create(_w, _h);
		if (kind == 3) {
			paper(_w, _h);
			return;
		}
		var _a = array_create(24, 0), _b = array_create(24, 0), i, _f, _hd, _n = array_length(heads), _tall = _h > _w ? 0.52 : 1, _from, _to, _zoom, _place = [0, 0, 0], _p = clamp(at / total, 0, 1), _x = 0, _y = 0;
		for (i = 0; i < _n; i++) {
			_hd = heads[i];
			_f = demo_face(_hd.w, _hd.open);
			_a[i * 4] = min(_f.open * (kind == 0 ? 1.7 : 1.45), 1.05);
			_a[i * 4 + 1] = _f.wide + 0.14 * (1 - _hd.talk);
			_a[i * 4 + 2] = _f.round;
			_a[i * 4 + 3] = _f.press;
			_b[i * 4] = _f.teeth;
			_b[i * 4 + 1] = _f.tongue;
			_b[i * 4 + 2] = _hd.turning;
			_b[i * 4 + 3] = _hd.nod;
		}
		switch (kind) {
			case 0:
				_place = [0.05 + 0.10 * sin(clock * 0.9), 0.06 * sin(clock * 1.7), 0.08 * sin(clock * 0.7)];
				_from = [-0.35 + 0.55 * _p, 0.10, 2.75 - 0.42 * _p];
				_to = [0.02, 0.0, 0];
				_zoom = 2.35;
				break;
			case 1:
				_place = [0.03 * sin(clock * 0.5), 0.16 + 0.025 * sin(clock * 0.8), 0];
				_from = [-0.30 + 0.55 * _p, -0.05, 4.7 - 0.5 * _p];
				_to = [0, 0.02, 0];
				_zoom = 3.05;
				_x = 0.03 + 0.035 * sin(clock * 1.9) * heads[0].talk;      // the brows
				_y = 0.16 * sin(clock * 0.6);
				break;
			case 2:
				// along the eggs, to the one who talks
				_x = clamp((look - 2.5) * 0.60, -1.0, 1.0);
				_from = [_x * 0.90, 0.56, 1.78];
				_to = [_x, 0.40, 0];
				_zoom = 2.35;
				_x = clamp((at - lines[4].start) / (lines[4].seconds + 0.5), 0, 1);
				_y = look;
				break;
		}
		surface_set_target(picture);
		shader_set(shader);
		shader_set_uniform_f(uniforms.u_size, _w, _h);
		shader_set_uniform_f(uniforms.u_clock, clock, eyes, _x, _y);
		shader_set_uniform_f(uniforms.u_from, _from[0], _from[1], _from[2]);
		shader_set_uniform_f(uniforms.u_at, _to[0], _to[1], _to[2]);
		shader_set_uniform_f(uniforms.u_zoom, _zoom * _tall);
		shader_set_uniform_f(uniforms.u_place, _place[0], _place[1], _place[2]);
		shader_set_uniform_f_array(uniforms.u_mouth, _a);
		shader_set_uniform_f_array(uniforms.u_mouth2, _b);
		var _rows = sharp > 1 ? 24 : 1;
		for (i = 0; i < _rows; i++) {
			draw_primitive_begin_texture(pr_trianglestrip, -1);
			draw_vertex_texture(0, _h * i / _rows, 0, i / _rows);
			draw_vertex_texture(_w, _h * i / _rows, 1, i / _rows);
			draw_vertex_texture(0, _h * (i + 1) / _rows, 0, (i + 1) / _rows);
			draw_vertex_texture(_w, _h * (i + 1) / _rows, 1, (i + 1) / _rows);
			draw_primitive_end();
			if (_rows > 1) draw_flush();
		}
		shader_reset();
		surface_reset_target();
	};

	/// The paper man. Each bone hangs on another one: its place is worked out from the one before, as in any 2D skeleton
	static paper = function(_w, _h) {
		var _hd = heads[0], _f = demo_face(_hd.w, _hd.open), _old = matrix_get(matrix_world), _z = max(_w / 1280, _h / 720), _beat = sin(clock * 5.2), _hip = 6 * sin(clock * 2.6), i, _s, _a, _b, _x, _y;
		surface_set_target(picture);
		draw_clear(c_black);
		if (_w > _h) _z *= 1.17 + 0.10 * clamp(at / total, 0, 1);      // slowly nearer
		pixel = 1 / _z;
		root = matrix_build(_w / 2 - 640 * _z, _h * 0.53 - 385 * _z, 0, 0, 0, 0, _z, _z, 1);
		shader_set(sh_bones);
		shader_set_uniform_f(uniforms.u_clock, clock, eyes, 0, 0);
		shader_set_uniform_f(uniforms.u_mouth, _f.open, _f.wide + 0.15 * (1 - _hd.talk), _f.round, _f.press);
		shader_set_uniform_f(uniforms.u_mouth2, _f.teeth, _f.tongue, 0, 0);
		piece(0, 640, 360, 0, 1280, 720, false);
		// the hip carries the chest, the chest the arms and the neck, the neck the head, the head its jaw, lips and hat
		var _cx = 640 + _hip, _cy = 585 + 3 * _beat, _ca = 2.5 * sin(clock * 2.6);
		for (i = -1; i <= 1; i += 2) {
			_x = _cx + lengthdir_x(98 * i, _ca) + lengthdir_x(92, _ca + 90);
			_y = _cy + lengthdir_y(98 * i, _ca) + lengthdir_y(92, _ca + 90);
			_a = _ca + i * (38 + 10 * sin(clock * 2.6 + i));
			_b = _a + i * (96 + 17 * sin(clock * 10.4 + i * 1.2) * (0.5 + 0.5 * _hd.talk));
			piece(2, _x, _y, _a, 90, 290, true);
			piece(3, _x + lengthdir_x(112, _a - 90), _y + lengthdir_y(112, _a - 90), _b, 130, 580, true);
		}
		piece(1, _cx, _cy, _ca, 270, 400, true);
		var _na = _ca * 0.5 + 5 * sin(clock * 1.3) + _hd.nod * 14, _nx = _cx + lengthdir_x(112, _ca + 90), _ny = _cy + lengthdir_y(112, _ca + 90), _hx = _nx + lengthdir_x(112, _na + 90), _hy = _ny + lengthdir_y(112, _na + 90) + 8 * _hd.nod * 4, _jaw = 78 + 40 * _f.open + 5 * _f.round - 3 * _f.press;
		piece(4, _hx + lengthdir_x(_jaw, _na - 90), _hy + lengthdir_y(_jaw, _na - 90), _na, 180, 140, true);
		piece(5, _hx, _hy, _na, 250, 260, true);
		_y = 82 + 15 * _f.open;
		piece(6, _hx + lengthdir_x(_y, _na - 90), _hy + lengthdir_y(_y, _na - 90), _na, 150, 130, false);
		_y = 62 - 3 * _f.open - 3 * _f.round;
		piece(8, _hx + lengthdir_x(_y, _na - 90), _hy + lengthdir_y(_y, _na - 90), _na + 1.5 * _beat, 150, 70, true);
		_y = 112;
		piece(7, _hx + lengthdir_x(_y, _na + 90), _hy + lengthdir_y(_y, _na + 90), _na + 2 * _beat, 430, 240, true);
		piece(10, 640, 625, 0, 1280, 190, false);
		shader_reset();
		matrix_set(matrix_world, _old);
		surface_reset_target();
	};

	/// One piece of paper, and the shadow below it
	static piece = function(_id, _x, _y, _angle, _wide, _high, _shade) {
		for (var i = _shade ? 1 : 0; i >= 0; i--) {
			matrix_set(matrix_world, matrix_multiply(matrix_build(_x + 9 * i, _y + 14 * i, 0, 0, 0, _angle, 1, 1, 1), root));
			shader_set_uniform_f(uniforms.u_piece, _id, _wide, _high, i);
			shader_set_uniform_f(uniforms.u_pixel, pixel * (abs(dcos(_angle)) + abs(dsin(_angle))));
			draw_primitive_begin_texture(pr_trianglestrip, -1);
			draw_vertex_texture(-_wide / 2, -_high / 2, 0, 0);
			draw_vertex_texture(_wide / 2, -_high / 2, 1, 0);
			draw_vertex_texture(-_wide / 2, _high / 2, 0, 1);
			draw_vertex_texture(_wide / 2, _high / 2, 1, 1);
			draw_primitive_end();
		}
	};

	static draw = function(_x, _y, _w, _h, _size) {
		static _names = ["Fish", "Moon", "Eggs", "Paper"];
		var _gw = display_get_gui_width(), _gh = display_get_gui_height(), _k = os_type == os_android || os_type == os_ios || os_browser != browser_not_a_browser ? 0.5 : 0.7, i, _tw, _t, _words, _bw = _size * 4.6;
		if (sharp > 0) _k = sharp;
		if (kind == 3 && sharp == 0) _k = 1;
		paint(max(16, round(_gw * _k)), max(16, round(_gh * _k)));
		gpu_set_texfilter(true);
		gpu_set_blendenable(false);
		draw_surface_stretched(picture, 0, 0, _gw, _gh);
		gpu_set_blendenable(true);
		if (obj_demo.clip != "") return;
		for (i = 0; i < 4; i++) if (demo_button(_gw - (_bw + _size * 0.4) * (4 - i) - _size * 0.5, _size * (_gh > _gw ? 3.2 : 0.6), _bw, _size * 2.1, _names[i], _size, i == kind)) show(i);
		if (line < 0 || at > lines[line].start + lines[line].seconds + 0.15 || at < 0) return;
		_words = demo_words(lines[line].file);
		_tw = min(_w, _size * 30);
		_t = demo_text(0, 0, _words, _tw - _size * 2, _size * 1.15, 0, 0);
		demo_plate((_gw - _tw) / 2, _gh - _t - _size * 2.2, _tw, _t + _size * 1.4, #0b0a12, 0.72);
		demo_text((_gw - _tw) / 2 + _size, _gh - _t - _size * 1.5, _words, _tw - _size * 2, _size * 1.15);
	};
}

// ------------------------------------------------------------------ clips

/// GMLIPSYNC_CLIP=<name>[-<one picture in N>] shows one scene without buttons or words and keeps every picture, 1/60 second apart. The
/// pictures are 1920 x 1080 raw RGBA (with -N: PNG). lines.txt says when each voice starts, for the sound of the clip.
function demo_clip_start() {
	with (obj_demo) {
		var _p = string_split(clip, "-"), _t = "", i, _l, _from, _keep, _names = ["fish", "moon", "eggs", "paper"];
		clip = _p[0];
		clip_every = array_length(_p) > 1 ? real(_p[1]) : 0;
		window_set_size(960, 540);
		display_set_gui_size(1920, 1080);
		if (array_get_index(_names, clip) >= 0) page = new DemoCast(array_get_index(_names, clip));
		else {
			// a part of the radio programme, with a camera of its own
			page = new DemoRadio();
			_l = clip == "duet" ? [4, 5] : (clip == "frog" ? [0, 2] : [3, 1]);
			_keep = [page.lines[_l[0]], page.lines[_l[1]]];
			_from = 0;
			for (i = 0; i < 2; i++) { _keep[i].start = _from; _from += _keep[i].seconds + 0.2; }
			page.lines = _keep;
			page.total = _from + 0.7 + 2.2;       // without the music at the end
			page.at = -0.25;
			page.clip = clip;
		}
		for (i = 0; i < array_length(page.lines); i++) _t += string_format(page.lines[i].start - page.at, 0, 4) + " " + page.lines[i].file + "\n";
		_l = file_text_open_write("gmlipsync_clip/lines.txt");
		file_text_write_string(_l, _t);
		file_text_close(_l);
	}
}

function demo_clip_draw() {
	static _small = -1;
	with (obj_demo) {
		clip_nr++;
		var _name = "gmlipsync_clip/" + clip + "_" + string_replace_all(string_format(clip_nr, 4, 0), " ", "0");
		if (clip_every == 0 || clip_nr mod clip_every == 1) {
			if (!surface_exists(_small)) _small = surface_create(1920, 1080);
			surface_set_target(_small);
			gpu_set_texfilter(true);
			gpu_set_blendenable(false);
			draw_surface_stretched(page.picture, 0, 0, 1920, 1080);
			gpu_set_blendenable(true);
			surface_reset_target();
			if (clip_every > 0) surface_save(_small, _name + ".png");
			else {
				var _b = buffer_create(1920 * 1080 * 4, buffer_fixed, 1);
				buffer_get_surface(_b, _small, 0);
				buffer_save(_b, _name + ".raw");
				buffer_delete(_b);
			}
		}
		if (page.at >= page.total - (variable_struct_exists(page, "bars") ? 2.25 : 0.05)) {
			show_debug_message("clip done");
			game_end();
		}
	}
}
