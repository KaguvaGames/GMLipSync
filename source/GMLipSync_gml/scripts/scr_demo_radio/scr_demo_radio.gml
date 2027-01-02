// The showcase: two puppets of felt make a radio programme at night. Their mouths get nothing but the numbers of GMLipSync.
// The scene is the shader sh_radio. The place of each camera, the captions and the order of the lines are here.

function DemoRadio() constructor {
	uniforms = {};
	picture = -1;
	clock = 0;
	at = -0.7;             // seconds of the programme
	line = -1;
	sound = -1;
	bars = true;
	clip = "";             // a camera of its own, for the clips
	sharp = obj_demo.film >= 0 || obj_demo.clip != "" ? 1.5 : 0;
	lines = [];
	heads = [{ w: array_create(15, 0), open: 0, talk: 0, turning: 0, nod: 0, eyes: 1, blink: 1.2 }, { w: array_create(15, 0), open: 0, talk: 0, turning: 0, nod: 0, eyes: 1, blink: 2.1 }];
	from = [0, 1.10, 3.6];
	to = [0, 0.86, 0];
	zoom = 2.55;
	shot = -1;
	total = 0;
	var _names = ["u_size", "u_clock", "u_from", "u_at", "u_zoom", "u_moss", "u_moss2", "u_plum", "u_plum2"], i, _files = ["moss_1", "plum_1", "moss_2", "plum_2", "moss_3", "plum_3", "moss_4", "plum_4"], _t;
	for (i = 0; i < array_length(_names); i++) uniforms[$ _names[i]] = shader_get_uniform(sh_radio, _names[i]);
	for (i = 0; i < array_length(_files); i++) {
		_t = demo_track(_files[i]);
		if (_t == undefined) continue;
		array_push(lines, { file: _files[i], who: i mod 2, start: total, seconds: lipsync_length(_t), track: _t, words: demo_words(_files[i]) });
		total += lipsync_length(_t) + (i == 6 ? 0.45 : 0.22);
	}
	total += 2.4;          // the music

	static finish = function() {
		audio_stop_all();
		if (surface_exists(picture)) surface_free(picture);
	};

	static step = function(_dt) {
		var i, _l, _h, _w, _t, _place, _now = -1;
		clock += _dt;
		at += _dt;
		if (at > total) {
			at = -0.7;
			line = -1;
		}
		for (i = 0; i < array_length(lines); i++) if (at >= lines[i].start && at < lines[i].start + lines[i].seconds) _now = i;
		if (_now >= 0 && _now != line) {
			line = _now;
			sound = demo_play(lines[line].file);
		}
		// where the sound really is counts, not the clock
		_place = demo_place(sound);
		if (_now >= 0 && _place >= 0) at = lerp(at, lines[_now].start + _place, abs(lines[_now].start + _place - at) > 0.12 ? 1 : 0.1);
		for (i = 0; i < 2; i++) {
			_h = heads[i];
			_l = _now >= 0 && lines[_now].who == i ? lines[_now] : undefined;
			_t = _l == undefined ? -1 : at - _l.start;
			_h.w = _l == undefined ? array_create(15, 0) : lipsync_weights(_l.track, _t);
			_h.open = _l == undefined ? 0 : lipsync_opening(_l.track, _t);
			_h.talk = lerp(_h.talk, _l == undefined ? 0 : 1, 1 - power(0.02, _dt));
			// the head goes with the voice; the one who listens looks across and nods
			_h.nod = lerp(_h.nod, -0.02 - 0.10 * _h.open * _h.talk + 0.03 * sin(clock * 2.3 + i * 2) + (_l == undefined ? 0.03 * sin(clock * 5) : 0), 1 - power(0.0005, _dt));
			_h.turning = lerp(_h.turning, (i == 0 ? 1 : -1) * (_l == undefined ? 0.20 : -0.10) + 0.05 * sin(clock * 0.9 + i * 3), 1 - power(0.03, _dt));
			_h.blink -= _dt;
			if (_h.blink < 0) _h.blink = 1.6 + 2.2 * frac(sin(clock * 91.7) * 43.7 + 7);
			_h.eyes = _h.blink < 0.14 ? abs(_h.blink / 0.07 - 1) : 1;
		}
		// after the last line the sign goes out and both rock with the music
		if (at > total - 2.2) for (i = 0; i < 2; i++) {
			heads[i].nod = 0.10 * sin((at - total) * 9);
			heads[i].turning = 0.16 * sin((at - total) * 4.5 + i * pi);
		}
		camera(_now, _dt);
		if (keyboard_check_pressed(ord("B"))) bars = !bars;
	};

	static camera = function(_now, _dt) {
		static _shots = [
			[0.0, 1.10, 3.60, 0.0, 0.90, 0, 2.75],        // both, from the front
			[0.25, 1.05, 2.50, -0.58, 1.00, 0, 3.30],     // the frog
			[-0.25, 1.05, 2.50, 0.58, 1.02, 0, 3.20],     // the monster
			[0.55, 1.12, 1.95, -0.60, 0.99, 0, 3.60],     // the frog's mouth
			[-0.50, 1.10, 1.95, 0.60, 0.98, 0, 3.70],     // the monster's mouth
			[0.05, 1.02, 2.90, 0.0, 0.98, 0, 2.55]        // both, near
		];
		static _plan = [1, 2, 3, 4, 3, 4, 1, 5];
		var _want = 0, i, _s, _drift = _now >= 0 ? at - lines[_now].start : 0, _k, _tall = display_get_gui_height() > display_get_gui_width();
		if (_now >= 0) _want = _plan[_now mod 8];
		else if (at > 0 && at < total - 2.2) _want = shot;
		_s = _shots[_want];
		// a new shot is a cut, the first one a slow ride
		_k = (shot < 0 || (_want != shot && !(shot == 0 && at < 1))) ? 1 : 1 - power(0.05, _dt);
		shot = _want;
		for (i = 0; i < 3; i++) {
			from[i] = lerp(from[i], _s[i] + (i == 0 ? 0.03 * _drift : 0), _k);
			to[i] = lerp(to[i], _s[3 + i], _k);
		}
		if (clip != "") {
			// one slow ride
			_k = clamp(at / (total - 2.2), 0, 1);
			_s = clip == "duet" ? [-0.34, 1.12, 2.75, -0.12, 1.00, 2.60, 0.34, 1.08, 2.60, -0.10, 1.00, 2.72] : (clip == "frog" ? [0.55, 1.14, 2.45, -0.56, 1.00, 3.35, 0.10, 1.04, 2.05, -0.60, 0.99, 3.55] : [-0.60, 1.02, 2.40, 0.56, 1.04, 3.20, -0.12, 1.14, 2.00, 0.60, 1.01, 3.45]);
			for (i = 0; i < 3; i++) from[i] = lerp(_s[i], _s[i + 6], _k);
			to = [lerp(_s[3], _s[9], _k), lerp(_s[4], _s[10], _k), 0];
			zoom = lerp(_s[5], _s[11], _k);
			return;
		}
		zoom = lerp(zoom, _s[6] * (1 + 0.015 * _drift) * (_tall ? (_want == 0 || _want == 5 ? 0.55 : 0.68) : 1), _k);
	};

	/// Draws the scene into the surface
	static paint = function(_w, _h) {
		if (surface_exists(picture) && (surface_get_width(picture) != _w || surface_get_height(picture) != _h)) surface_free(picture);
		if (!surface_exists(picture)) picture = surface_create(_w, _h);
		var _f = [demo_face(heads[0].w, heads[0].open), demo_face(heads[1].w, heads[1].open)], i, _on = at > total - 2.2 ? 0.06 : (at < -0.35 ? 0.06 : 1), _u = [["u_moss", "u_moss2"], ["u_plum", "u_plum2"]];
		surface_set_target(picture);
		shader_set(sh_radio);
		shader_set_uniform_f(uniforms.u_size, _w, _h);
		shader_set_uniform_f(uniforms.u_clock, clock, heads[0].eyes, heads[1].eyes, _on);
		shader_set_uniform_f(uniforms.u_from, from[0], from[1], from[2]);
		shader_set_uniform_f(uniforms.u_at, to[0], to[1], to[2]);
		shader_set_uniform_f(uniforms.u_zoom, zoom);
		for (i = 0; i < 2; i++) {
			shader_set_uniform_f(uniforms[$ _u[i][0]], _f[i].open, _f[i].wide + 0.12 * (1 - heads[i].talk), _f[i].round, _f[i].press);
			shader_set_uniform_f(uniforms[$ _u[i][1]], _f[i].teeth, _f[i].tongue, heads[i].turning, heads[i].nod);
		}
		// the film is so large that one draw could take seconds, and then the system resets the graphics card: it is drawn in strips
		var _n = sharp > 1 ? 24 : 1;
		for (i = 0; i < _n; i++) {
			draw_primitive_begin_texture(pr_trianglestrip, -1);
			draw_vertex_texture(0, _h * i / _n, 0, i / _n);
			draw_vertex_texture(_w, _h * i / _n, 1, i / _n);
			draw_vertex_texture(0, _h * (i + 1) / _n, 0, (i + 1) / _n);
			draw_vertex_texture(_w, _h * (i + 1) / _n, 1, (i + 1) / _n);
			draw_primitive_end();
			if (_n > 1) draw_flush();
		}
		shader_reset();
		surface_reset_target();
	};

	static draw = function(_x, _y, _w, _h, _size) {
		var _gw = display_get_gui_width(), _gh = display_get_gui_height(), _k = os_type == os_android || os_type == os_ios || os_browser != browser_not_a_browser ? 0.5 : 0.7, _l, i, _t, _names, _bw, _v, _tw;
		if (sharp > 0) _k = sharp;
		paint(max(16, round(_gw * _k)), max(16, round(_gh * _k)));
		gpu_set_texfilter(true);
		gpu_set_blendenable(false);
		draw_surface_stretched(picture, 0, 0, _gw, _gh);
		gpu_set_blendenable(true);
		_l = line >= 0 && at < lines[line].start + lines[line].seconds + 0.15 && at >= 0 ? lines[line] : undefined;
		if (clip == "" && _l != undefined) {
			_tw = min(_w, _size * 30);
			_t = demo_text(0, 0, _l.words, _tw - _size * 2, _size * 1.15, 0, 0);
			demo_plate((_gw - _tw) / 2, _gh - _t - _size * 3.3, _tw, _t + _size * 2.5, #0b0a12, 0.72);
			demo_text((_gw - _tw) / 2 + _size, _gh - _t - _size * 2.9, _l.who == 0 ? "Moss" : "Plum", _tw, _size * 0.85, _l.who == 0 ? #b9e06a : #e29bff);
			demo_text((_gw - _tw) / 2 + _size, _gh - _t - _size * 1.8, _l.words, _tw - _size * 2, _size * 1.15);
			if (bars) {
				// what GMLipSync says: the 15 mouths
				_names = lipsync_names(LIPSYNC_SOUNDS);
				_bw = _size * 1.55;
				var _left = _gw - _bw * 15 - _size * 1.2, _top = _size * 0.7;
				if (_left < _size * 9) {
					_bw = (_gw - _size * 2) / 15;
					_left = _size;
					_top = _size * 3.2;
				}
				demo_plate(_left - _size * 0.4, _top, _bw * 15 + _size * 0.8, _size * 4.1, #0b0a12, 0.6);
				for (i = 0; i < 15; i++) {
					_v = heads[_l.who].w[i];
					demo_plate(_left + i * _bw + _bw * 0.18, _top + _size * 0.5, _bw * 0.64, _size * 2.4, #2c2636, 0.8, 4);
					if (_v > 0.02) demo_plate(_left + i * _bw + _bw * 0.18, _top + _size * (0.5 + 2.4 * (1 - _v)), _bw * 0.64, _size * 2.4 * _v, _l.who == 0 ? #a9dc4f : #d77bff, 1, 4);
					demo_text(_left + i * _bw + (_bw - string_width(_names[i]) * _size * 0.62 / 44) / 2, _top + _size * 3.05, _names[i], _bw * 2, _size * 0.62, #c9c2d6);
				}
			}
		}
	};
}

// ------------------------------------------------------------------ the film and the pictures

function demo_film_start() {
	with (obj_demo) {
		window_set_size(1280, 720);
		display_set_gui_size(1280, 720);
		open(0);
		var _l = page.lines, _t = "", i;
		for (i = 0; i < array_length(_l); i++) _t += string_format(_l[i].start + 0.7, 0, 4) + " " + _l[i].file + "\n";
		var _f = file_text_open_write("gmlipsync_show/lines.txt");    // for the sound of the film
		file_text_write_string(_f, _t);
		file_text_close(_f);
	}
}

function demo_film_step() {
	with (obj_demo) if (film > 1 && page.at >= page.total - 0.1) game_end();
}

function demo_film_draw() {
	with (obj_demo) {
		var _a = clamp((page.at - page.total + 1.9) * 2.5, 0, 1);
		if (_a > 0) {
			draw_set_alpha(_a * 0.62);
			draw_rectangle_colour(0, 0, 1280, 720, c_black, c_black, c_black, c_black, false);
			draw_set_alpha(1);
			draw_set_halign(fa_center);
			draw_text_transformed_colour(640, 270, "GMLipSync", 2.6, 2.6, 0, #ffd479, #ffd479, #ffd479, #ffd479, _a);
			draw_text_transformed_colour(640, 420, "Mouths that move with the voice, in pure GML", 0.8, 0.8, 0, c_white, c_white, c_white, c_white, _a);
			draw_set_halign(fa_left);
		}
		if (film > 0) screen_save("gmlipsync_show/" + string_replace_all(string_format(film, 5, 0), " ", "0") + ".png");
		film++;
	}
}

function demo_shots_step() {
	with (obj_demo) {
		var _p = shot_at div 90, _k = shot_at mod 90, _n = array_length(pages);
		if (_p > _n * 2 + 1) {
			show_debug_message("shots done");
			game_end();
			return;
		}
		if (_p == _n + 1 && _k == 0) window_set_size(430, 860);      // as on a phone held upright
		_p = _p mod (_n + 1);
		if (_k == 1 && _p > 0) open(_p - 1);
		if (_k == 20) shot_began = get_timer();
		if (_k == 80) show_debug_message($"page {shot_at div 90}: {round(60000000 / (get_timer() - shot_began))} frames a second at {window_get_width()} x {window_get_height()}");
		if (_k == 88) screen_save($"gmlipsync_shot_{shot_at div 90}.png");
		if (_k == 89) close();
		shot_at++;
	}
}
