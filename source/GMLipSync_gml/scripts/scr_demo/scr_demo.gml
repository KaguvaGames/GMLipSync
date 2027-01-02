// The demo's own helpers: buttons, text, the switches of the self-test. Not part of GMLipSync.

/// A switch from an environment variable, the command line (-autotest), the page's address (?autotest=1) or the file demo_switches.txt
function demo_switch(_name) {
	static _file = undefined;
	var i, _p, _v;
	if (_file == undefined) {
		_file = {};
		if (file_exists("demo_switches.txt")) {
			var _f = file_text_open_read("demo_switches.txt"), _w = string_split(file_text_read_string(_f), ";", true);
			file_text_close(_f);
			for (i = 0; i < array_length(_w); i++) {
				_p = string_split(_w[i], "=");
				if (array_length(_p) == 2) variable_struct_set(_file, _p[0], _p[1]);
			}
		}
	}
	if (variable_struct_exists(_file, _name)) return variable_struct_get(_file, _name);
	_v = environment_get_variable("GMLIPSYNC_" + string_upper(_name));
	if (is_string(_v) && _v != "") return _v;
	for (i = 0; i <= parameter_count(); i++) {
		_p = parameter_string(i);
		if (_p == "-" + _name) return "1";
		if (string_pos(_name + "=", _p) == 1) return string_delete(_p, 1, string_length(_name) + 1);
	}
	return "";
}


/// One unit of the screen: a pixel on a small phone, more on bigger screens
function demo_unit() {
	var _w = display_get_gui_width(), _h = display_get_gui_height(), _tall = _h > _w;
	return clamp(min(_w / (_tall ? 430 : 1120), _h / (_tall ? 780 : 640)), 0.5, 5);
}

/// Text in a column. Returns its height; draws only when _alpha is above 0
function demo_text(_left, _top, _text, _width, _size, _colour = c_white, _alpha = 1) {
	var _s = _size / 44;    // the font is 44 pixels high
	draw_set_halign(fa_left);
	draw_set_valign(fa_top);
	if (_alpha > 0) draw_text_ext_transformed_colour(_left, _top, _text, 56, _width / _s, _s, _s, 0, _colour, _colour, _colour, _colour, _alpha);
	return string_height_ext(_text, 56, _width / _s) * _s;
}

/// A dark, round plate
function demo_plate(_left, _top, _width, _height, _colour = #0b141d, _alpha = 0.8, _round = 16) {
	draw_set_alpha(_alpha);
	draw_set_colour(_colour);
	draw_roundrect_ext(_left, _top, _left + _width, _top + _height, _round, _round, false);
	draw_set_alpha(1);
	draw_set_colour(c_white);
}

/// A button. True when it was clicked. _chosen: is it the marked one? Leave it out, and it lights up under the mouse
function demo_button(_left, _top, _width, _height, _text, _size, _chosen = undefined, _enabled = true) {
	var _mx = device_mouse_x_to_gui(0), _my = device_mouse_y_to_gui(0), _over = _mx >= _left && _my >= _top && _mx < _left + _width && _my < _top + _height;
	var _lit = _enabled && (_chosen == undefined ? _over : _chosen);
	demo_plate(_left, _top, _width, _height, _lit ? #b8651b : #1a2a3b, _lit ? 0.95 : 0.85);
	// one line: long words get smaller letters
	_size = min(_size, (_width - _size * 0.9) * 44 / max(1, string_width(_text)));
	demo_text(_left + min(_size * 0.7, (_width - string_width(_text) * _size / 44) / 2), _top + (_height - _size * 56 / 44) / 2, _text, _width * 2, _size, _enabled ? c_white : #71808e);
	if (!_over || !obj_demo.clicked) return false;
	obj_demo.clicked = false;    // nobody else gets this click
	return _enabled;
}

/// A voice of the demo: { sound, seconds, buffer, wav }. The WAV files are included files; GameMaker makes a sound of the samples
function demo_voice(_file) {
	static _all = {};
	if (_all[$ _file] != undefined) return _all[$ _file];
	var _b = buffer_load("voice/" + _file + ".wav"), _w = __lipsync_wav(_b), _f = buffer_create(_w.bytes, buffer_fixed, 2);
	buffer_copy(_b, _w.offset, _w.bytes, _f, 0);
	buffer_delete(_b);
	var _sound;
	if (os_browser == browser_not_a_browser) _sound = audio_create_buffer_sound(_f, buffer_s16, _w.rate, 0, _w.bytes, audio_mono);
	else {
		// GameMaker's web player reads 16-bit samples wrongly (moved down by 1, so the lower half is cut off). With 8 bits it is right
		var _n = _w.bytes div 2, _g = buffer_create(_n, buffer_fixed, 1);
		for (var _i = 0; _i < _n; _i++) buffer_poke(_g, _i, buffer_u8, clamp(round(buffer_peek(_f, _i * 2, buffer_s16) / 256) + 128, 0, 255));
		_sound = audio_create_buffer_sound(_g, buffer_u8, _w.rate, 0, _n, audio_mono);
		buffer_delete(_g);
	}
	_all[$ _file] = { buffer: _f, rate: _w.rate, seconds: _w.bytes / 2 / _w.rate, sound: _sound };
	return _all[$ _file];
}

/// What each voice says, for the text hint and the captions
function demo_words(_file) {
	switch (_file) {
		case "moss_1": return "Good evening, and welcome to Radio Moon! I'm Moss.";
		case "plum_1": return "And I'm Plum. Tonight, we ask a very big question.";
		case "moss_2": return "How do our mouths know what we are saying?";
		case "plum_2": return "Nobody drew them, Moss. They listen to our voices.";
		case "moss_3": return "Oh! So if I say: bubble, bubble, bubble...";
		case "plum_3": return "Then your lips meet, every time. Beautiful!";
		case "moss_4": return "Wow! Fish, shoes, moon!";
		case "plum_4": return "Stay with us. We will be back after the music.";
		case "fish_1": return "Hello up there! Welcome to my bowl.";
		case "fish_2": return "Bubble, bubble, bubble! More food, please!";
		case "moon_1": return "Good evening, little world. I am the moon.";
		case "moon_2": return "Close your eyes, and dream of home.";
		case "egg_1": return "Good morning, everybody!";
		case "egg_2": return "Is it breakfast?";
		case "egg_3": return "Nobody move!";
		case "egg_4": return "I am not a boiled egg.";
		case "egg_5": return "Oh, I feel funny.";
		case "egg_6": return "Mama?";
		case "bones_1": return "¡Buenas noches, amigos! Bailamos, cantamos, ¡y bebemos chocolate!";
		case "bones_2": return "¡Viva la fiesta!";
	}
	return "Buenas noches, amigos. La boca se mueve con la voz, en cualquier idioma.";
}

/// The finished track of a voice: a small file, made once with lipsync_make and lipsync_save (start the demo with -make)
function demo_track(_file) {
	static _all = {};
	if (_all[$ _file] == undefined) _all[$ _file] = lipsync_load("voice/" + _file + ".json");
	return _all[$ _file];
}

/// Plays a voice of the demo. In the self-test and the film nothing is heard
function demo_play(_file) {
	audio_stop_all();
	if (obj_demo.film >= 0 || obj_demo.clip != "" || obj_demo.shot_at >= 0) return -1;
	return audio_play_sound(demo_voice(_file).sound, 1, false);
}

/// The place of a sound that plays, or -1 when it has ended
function demo_place(_sound) {
	return (_sound >= 0 && audio_is_playing(_sound)) ? audio_sound_get_track_position(_sound) : -1;
}

/// A mouth drawn with lines and shapes: _w are the 15 weights of LIPSYNC_SOUNDS, _open how loud it is. For the 2D pages
function demo_mouth(_x, _y, _size, _w, _open, _lip = #c2453a, _skin = #f2c49b) {
	var _p = demo_face(_w, _open), _a = _size * (1 + 0.22 * _p.wide - 0.5 * _p.round), _b = _size * (0.03 + 0.62 * _p.open + 0.2 * _p.round + 0.03 * _p.teeth), i, _n = 28, _c, _s, _th = _size * 0.13 * (1 - 0.45 * _p.press);
	draw_set_colour(_lip);
	draw_ellipse(_x - _a - _th, _y - _b - _th, _x + _a + _th, _y + _b + _th, false);
	draw_set_colour(#3a0d14);
	draw_ellipse(_x - _a, _y - _b, _x + _a, _y + _b, false);
	if (_b > _size * 0.09) {
		// the tongue, and the upper teeth, cut off by the edge of the mouth
		draw_set_colour(#e0626c);
		draw_primitive_begin(pr_trianglefan);
		var _ty = _y + _b * (0.95 - 0.9 * _p.tongue);
		draw_vertex(_x, _ty);
		for (i = 0; i <= _n; i++) {
			_c = _x + lengthdir_x(_a * 0.72, i * 360 / _n);
			_s = _ty + lengthdir_y(_b * 0.55, i * 360 / _n);
			draw_vertex(_c, clamp(_s, _y - _b * 0.9, _y + _b * sqrt(max(0, 1 - sqr((_c - _x) / _a))) * 0.97));
		}
		draw_primitive_end();
	}
	if (_b > _size * 0.05) {
		draw_set_colour(#fff8ea);
		var _low = _y - _b + min(_b * 0.62, _size * 0.17) + _size * 0.10 * _p.teeth;
		draw_primitive_begin(pr_trianglestrip);
		for (i = 0; i <= _n; i++) {
			_c = lerp(-0.82, 0.82, i / _n);
			_s = _y - _b * sqrt(1 - _c * _c) * 0.98;
			draw_vertex(_x + _a * _c, _s);
			draw_vertex(_x + _a * _c, max(_s, _low));
		}
		draw_primitive_end();
	}
	draw_set_colour(c_white);
}

/// From the 15 weights to what a mouth of flesh or felt does: how far it opens, how wide, how round, and so on. Numbers that look good, found by trying
function demo_face(_w, _open) {
	var _r = { open: 0, wide: 0, round: 0, press: 0, teeth: 0, tongue: 0 }, i, _v;
	//                      sil PP FF    TH    DD    kk    CH    SS    nn    RR    aa    E     ih    oh    ou
	static _jaw = [         0, 0, 0,    0.20, 0.17, 0.26, 0.12, 0.09, 0.24, 0.20, 0.95, 0.55, 0.28, 0.55, 0.12];
	static _wide = [        0.05, 0, 0, 0.10, 0.15, 0.15, -0.1, 0.55, 0.15, 0,    0.10, 0.40, 0.80, 0,    0];
	static _round = [       0, 0, 0,    0,    0,    0,    0.60, 0,    0,    0.45, 0,    0,    0,    0.65, 1.0];
	static _teeth = [       0, 0, 1,    0.2,  0,    0,    0.2,  0.4,  0,    0,    0,    0,    0,    0,    0];
	static _tongue = [      0, 0, 0,    0.7,  0.6,  0.1,  0,    0.1,  0.8,  0.2,  0,    0,    0.1,  0,    0];
	for (i = 0; i < 15; i++) {
		_v = _w[i];
		_r.open += _v * _jaw[i];
		_r.wide += _v * _wide[i];
		_r.round += _v * _round[i];
		_r.teeth += _v * _teeth[i];
		_r.tongue += _v * _tongue[i];
	}
	_r.press = _w[1];
	_r.open *= 0.55 + 0.6 * _open;
	return _r;
}
