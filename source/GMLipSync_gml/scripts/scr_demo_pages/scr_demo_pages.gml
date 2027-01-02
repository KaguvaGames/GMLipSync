// The small pages of the demo, one for each part of GMLipSync. The showcase is in scr_demo_radio.

function demo_pages() {
	return [
		{ name: "Radio Moon", about: "The showcase: two puppets talk, and their lips, teeth and tongues follow the voice", make: function() { return new DemoRadio(); } },
		{ name: "More characters", about: "A fish, the moon, six eggs, and a 2D skeleton of paper that speaks Spanish", make: function() { return new DemoCast(); } },
		{ name: "Drawings", about: "One picture at a time, as in a cartoon: 9 mouths, and the list of what comes when", make: function() { return new DemoCartoon(); } },
		{ name: "All the sets", about: "15 sounds, 9 or 10 drawings, 5 vowels, or the 17 shapes of a 3D face", make: function() { return new DemoSets(); } },
		{ name: "Make a track", about: "From a WAV file to a track, a little in each step, with and without the text", make: function() { return new DemoMake(); } },
		{ name: "Live", about: "Sound that comes bit by bit, as from a microphone or a voice chat", make: function() { return new DemoLive(); } },
		{ name: "A crowd", about: "60 people with one flap for a mouth: only the loudness counts", make: function() { return new DemoCrowd(); } }
	];
}

/// What all pages have. finish is called on the way back to the menu
function DemoPage() constructor {
	static finish = function() { audio_stop_all(); };
	static step = function(_dt) { };
}

/// A voice that plays again and again, for a page. seconds is its place, also in the self-test where nothing is heard
function DemoPlayer(_files) constructor {
	files = _files;
	nr = -1;
	file = "";
	seconds = 0;
	long = 0;
	sound = -1;
	static start = function(_nr) {
		nr = _nr mod array_length(files);
		file = files[nr];
		long = demo_voice(file).seconds;
		sound = demo_play(file);
		seconds = 0;
	};
	static step = function(_dt) {
		if (nr < 0) start(0);
		var _p = demo_place(sound);
		seconds += _dt;
		if (_p >= 0) seconds = _p;
		if (seconds > long + 0.6) start(nr + 1);
	};
}

/// A round face for the 2D pages
function demo_head(_x, _y, _r, _colour, _look = 0, _eyes = 1) {
	draw_set_colour(merge_colour(_colour, c_black, 0.35));
	draw_circle(_x, _y + _r * 0.04, _r * 1.04, false);
	draw_set_colour(_colour);
	draw_circle(_x, _y, _r, false);
	for (var i = -1; i <= 1; i += 2) {
		draw_set_colour(c_white);
		draw_ellipse(_x + i * _r * 0.36 - _r * 0.19, _y - _r * 0.34 - _r * 0.23 * _eyes, _x + i * _r * 0.36 + _r * 0.19, _y - _r * 0.34 + _r * 0.23 * _eyes, false);
		draw_set_colour(#221a2c);
		if (_eyes > 0.3) draw_circle(_x + i * _r * 0.36 + _look * _r * 0.07, _y - _r * 0.32, _r * 0.10, false);
	}
	draw_set_colour(c_white);
}

/// The 15 weights that belong to one drawing of the cartoon set, to draw it
function demo_drawing(_shape) {
	static _of = [1, 5, 11, 10, 13, 14, 2, 8, 0];    // A PP, B kk, C E, D aa, E oh, F ou, G FF, H nn, X sil
	var _w = array_create(15, 0);
	_w[_of[_shape]] = 1;
	return _w;
}

// ------------------------------------------------------------------ pages

function DemoCartoon() : DemoPage() constructor {
	player = new DemoPlayer(["plum_2", "moss_3", "plum_3", "moss_4"]);
	static step = function(_dt) { player.step(_dt); };
	static draw = function(_x, _y, _w, _h, _size) {
		if (player.nr < 0) return;
		var _t = demo_track(player.file), _tall = _h > _w, _shape = lipsync_shape(_t, player.seconds, LIPSYNC_CARTOON), _names = lipsync_names(LIPSYNC_CARTOON), i, _c, _bw = _w / 9, _bt = min(_bw, _size * 5.5), _bx, _r, _cues, _lx, _ly;
		_r = min(_h * 0.20, _w * 0.32, (_h - _bt * 0.62 - _size * (_tall ? 15 : 11.5)) / 2.5);
		demo_head(_x + _w / 2, _y + _r * 1.15, _r, #f0b48a);
		demo_mouth(_x + _w / 2, _y + _r * 1.62, _r * 0.42, demo_drawing(_shape), 1);
		_ly = _y + _r * 2.5;
		_ly += demo_text(_x, _ly, demo_words(player.file), _w, _size * 1.1, #ffe9d2) + _size;
		// the nine drawings
		for (i = 0; i < 9; i++) {
			_bx = _x + i * _bw;
			demo_plate(_bx + 2, _ly, _bw - 4, _bt * 0.62 + _size * 1.5, i == _shape ? #b8651b : #1a2a3b, 0.9, 8);
			demo_mouth(_bx + _bw / 2, _ly + _bt * 0.36, _bt * 0.24, demo_drawing(i), 1);
			demo_text(_bx + _bw / 2 - _size * 0.25, _ly + _bt * 0.62 + _size * 0.2, _names[i], _bw, _size * 0.9);
		}
		_ly += _bt * 0.62 + _size * 2.6;
		// the timeline
		_cues = lipsync_cues(_t, LIPSYNC_CARTOON);
		_c = _w / player.long;
		demo_plate(_x, _ly, _w, _size * 2, #101c28, 0.9, 6);
		for (i = 0; i < array_length(_cues); i++) if (_cues[i].shape != 8) {
			_lx = _x + _cues[i].time * _c;
			demo_plate(_lx, _ly + 2, max(2, _cues[i].length * _c - 2), _size * 2 - 4, merge_colour(#2d6a8a, #d98a3d, _cues[i].shape / 8), 1, 3);
			if (_cues[i].length * _c > _size * 0.8) demo_text(_lx + _cues[i].length * _c / 2 - _size * 0.25, _ly + _size * 0.5, _cues[i].name, _size * 3, _size * 0.8);
		}
		draw_line_width_colour(_x + min(player.seconds, player.long) * _c, _ly - _size * 0.4, _x + min(player.seconds, player.long) * _c, _ly + _size * 2.4, max(2, _size * 0.15), c_white, c_white);
		demo_text(_x, _ly + _size * 2.9, "lipsync_shape gives the drawing for now, lipsync_cues the whole list. No drawing is shorter than the eye can follow.", _w, _size * 0.85, #a9bccb);
	};
}

function DemoSets() : DemoPage() constructor {
	player = new DemoPlayer(["moss_1", "plum_1", "moss_2", "luna_es"]);
	static step = function(_dt) { player.step(_dt); };
	static draw = function(_x, _y, _w, _h, _size) {
		if (player.nr < 0) return;
		static _titles = ["LIPSYNC_SOUNDS: 15 kinds of sound", "LIPSYNC_CARTOON: 9 drawings", "LIPSYNC_CLASSIC: 10 drawings", "LIPSYNC_VOWELS: 5 vowels of 3D avatars", "LIPSYNC_FACE: 17 shapes of a 3D face"];
		var _t = demo_track(player.file), s, i, _v, _n, _tall = _h > _w, _cols = _tall ? 2 : 3, _cw = _w / _cols, _cx, _cy, _top, _bh, _label, _bar, _left, _names;
		static _columns = [[0, 1, 1, 0, 2], [0, 0, 1, 0, 1]];     // which column a set goes to: wide, upright
		_top = _y + demo_text(_x, _y, demo_words(player.file), _w, _size * 1.05, #ffe9d2) + _size;
		_left = [_top, _top, _top];
		_bh = min(_size * 1.15, (_y + _h - _top - _size * (_tall ? 9 : 5)) / (_tall ? 29 : 20));
		for (s = 0; s < 5; s++) {
			_v = lipsync_weights(_t, player.seconds, s);
			_names = lipsync_names(s);
			_n = array_length(_v);
			_label = min(_size * (s == 4 ? 11.4 : 7.4), _cw * (s == 4 ? 0.66 : 0.52));     // the names of a face are long
			_bar = _cw - _label - _size;
			i = _columns[_tall ? 1 : 0][s];
			_cx = _x + i * _cw;
			_cy = _left[i];
			_cy += demo_text(_cx, _cy, _titles[s], _cw - _size, _size * 0.85, #ffd479) + _size * 0.3;
			for (var k = 0; k < _n; k++) {
				demo_text(_cx, _cy, _names[k], _cw, _bh * 0.86, #a9bccb);
				demo_plate(_cx + _label, _cy + _bh * 0.2, _bar, _bh * 0.65, #16222e, 0.9, 3);
				if (_v[k] > 0.01) demo_plate(_cx + _label, _cy + _bh * 0.2, max(3, _bar * min(1, _v[k])), _bh * 0.65, make_colour_hsv(24 + s * 30, 170, 235), 1, 3);
				_cy += _bh;
			}
			_left[i] = _cy + _size * 0.7;
		}
	};
}

function DemoMake() : DemoPage() constructor {
	files = ["plum_1", "moss_4", "luna_es"];
	nr = 0;
	tracks = [undefined, undefined];
	took = [0, 0];
	seconds = 0;
	sound = -1;
	static finish = function() {
		audio_stop_all();
		lipsync_cancel(tracks[0]);
		lipsync_cancel(tracks[1]);
	};
	static begin_all = function() {
		finish();
		var _f = "voice/" + files[nr] + ".wav";
		tracks[0] = lipsync_make_file(_f);
		tracks[1] = lipsync_make_file(_f, demo_words(files[nr]), files[nr] == "luna_es" ? "es" : "en");
		took = [0, 0];
		seconds = -1;
	};
	begin_all();
	static step = function(_dt) {
		var i, _t, _all = true;
		for (i = 0; i < 2; i++) {
			_t = get_timer();
			if (tracks[i] != undefined && !tracks[i].ready) {
				lipsync_work(tracks[i], 5);
				took[i] += (get_timer() - _t) / 1000;
				_all = false;
				break;
			}
		}
		if (!_all) return;
		if (seconds < 0 || seconds > lipsync_length(tracks[0]) + 0.8) {
			sound = demo_play(files[nr]);
			seconds = 0;
		}
		seconds += _dt;
		if (demo_place(sound) >= 0) seconds = demo_place(sound);
	};
	static draw = function(_x, _y, _w, _h, _size) {
		var i, _tall = _h > _w, _bw = _tall ? _w : _w / 2 - _size, _bx, _by, _r, _t, _ready, _names = ["Without the text", "With the text"], _d;
		_by = _y + demo_text(_x, _y, demo_words(files[nr]), _w, _size * 1.1, #ffe9d2) + _size;
		for (i = 0; i < 2; i++) {
			_t = tracks[i];
			_bx = _x + (_tall ? 0 : i * (_bw + _size * 2));
			_r = min(_bw * 0.26, (_h - _size * 12) * (_tall ? 0.18 : 0.40));
			_ready = _t != undefined && _t.ready;
			demo_plate(_bx, _by, _bw, _r * 2.3 + _size * 5, #101c28, 0.85);
			demo_text(_bx + _size, _by + _size * 0.6, _names[i], _bw, _size, #ffd479);
			demo_head(_bx + _bw / 2, _by + _size * 2.2 + _r, _r, i == 0 ? #9cc4d8 : #a8d38c);
			demo_mouth(_bx + _bw / 2, _by + _size * 2.2 + _r * 1.45, _r * 0.42, _ready ? lipsync_weights(_t, seconds) : array_create(15, 0), _ready ? lipsync_opening(_t, seconds) : 0);
			_d = _t == undefined ? 0 : lipsync_progress(_t);
			demo_plate(_bx + _size, _by + _r * 2.3 + _size * 2.4, _bw - _size * 2, _size * 0.5, #22384c, 1, 4);
			demo_plate(_bx + _size, _by + _r * 2.3 + _size * 2.4, max(4, (_bw - _size * 2) * _d), _size * 0.5, #ffb14d, 1, 4);
			demo_text(_bx + _size, _by + _r * 2.3 + _size * 3.2, _ready ? $"{string_format(lipsync_length(_t), 0, 1)} s of sound, worked out in {round(took[i])} ms" + (i == 1 ? $", the text fits {round(lipsync_agreement(_t) * 100)}%" : "") : "working, 5 ms in each step", _bw - _size * 2, _size * 0.8, #a9bccb);
			if (_tall) _by += _r * 2.3 + _size * 6;
		}
		if (!_tall) _by += _r * 2.3 + _size * 6;
		if (demo_button(_x, _by, min(_w, _size * 14), _size * 2.6, "Another voice", _size * 1.05)) {
			nr = (nr + 1) mod array_length(files);
			begin_all();
		}
	};
}

function DemoLive() : DemoPage() constructor {
	player = new DemoPlayer(["moss_2", "plum_2", "moss_3", "plum_3"]);
	live = undefined;
	given = 0;
	was = -1;
	cost = 0;
	sound_time = 0;
	trail = [];
	static step = function(_dt) {
		player.step(_dt);
		if (player.nr != was) {
			was = player.nr;
			given = 0;
			live = lipsync_live(demo_voice(player.file).rate);
		}
		// everything that was heard since the last step, as a microphone would give it
		var _v = demo_voice(player.file), _to = clamp(floor(player.seconds * _v.rate), 0, buffer_get_size(_v.buffer) / 2), _t = get_timer();
		if (_to > given) {
			lipsync_live_add(live, _v.buffer, given * 2, (_to - given) * 2);
			cost += get_timer() - _t;
			sound_time += (_to - given) / _v.rate;
			given = _to;
		}
		array_push(trail, lipsync_live_weights(live));
		if (array_length(trail) > 150) array_delete(trail, 0, 1);
	};
	static draw = function(_x, _y, _w, _h, _size) {
		if (live == undefined) return;
		var _tall = _h > _w, _r = min(_h * 0.24, _w * 0.30), i, j, _n = array_length(trail), _top, _ch, _cw, _names = lipsync_names(LIPSYNC_SOUNDS), _v;
		demo_head(_x + _w / 2, _y + _r * 1.1, _r, #c9a6e0);
		demo_mouth(_x + _w / 2, _y + _r * 1.57, _r * 0.42, lipsync_live_weights(live), lipsync_live_opening(live), #8a3a86);
		_top = _y + _r * 2.4;
		_top += demo_text(_x, _top, "The sound is given in small pieces while it plays, and nobody tells what will come. The mouth is about 0.07 seconds behind.", _w, _size * 0.95, #ffe9d2) + _size * 0.8;
		_ch = min(_size, (_h - (_top - _y) - _size * 3) / 15);
		_cw = (_w - _size * 3) / 150;
		for (i = 0; i < 15; i++) demo_text(_x, _top + i * _ch, _names[i], _size * 4, _ch * 0.9, #a9bccb);
		demo_plate(_x + _size * 3, _top, _w - _size * 3, _ch * 15, #0c1620, 0.9, 4);
		for (j = 0; j < _n; j++) for (i = 0; i < 15; i++) {
			_v = trail[j][i];
			if (_v > 0.06) {
				draw_set_colour(merge_colour(#0c1620, make_colour_hsv(i * 15, 150, 250), min(1, _v * 1.2)));
				draw_rectangle(_x + _size * 3 + j * _cw, _top + i * _ch, _x + _size * 3 + (j + 1) * _cw, _top + (i + 1) * _ch - 1, false);
			}
		}
		draw_set_colour(c_white);
		if (sound_time > 0.2) demo_text(_x, _top + _ch * 15 + _size * 0.6, $"This costs {string_format(cost / sound_time / 10000, 0, 1)}% of the time", _w, _size * 0.85, #a9bccb);
	};
}

function DemoCrowd() : DemoPage() constructor {
	player = new DemoPlayer(["moss_1", "plum_1", "plum_2", "moss_2"]);
	static step = function(_dt) { player.step(_dt); };
	static draw = function(_x, _y, _w, _h, _size) {
		if (player.nr < 0) return;
		var _cols = _h > _w ? 6 : 12, _rows = 60 div _cols, i, _cw = _w / _cols, _ch = (_h - _size * 3) / _rows, _r = min(_cw, _ch) * 0.40, _t = demo_track(player.file), _o, _cx, _cy, _took = get_timer();
		for (i = 0; i < 60; i++) {
			// everyone says the same, but not at the same moment
			_o = lipsync_opening(_t, player.seconds - 0.012 * (i mod _cols) - 0.03 * (i div _cols));
			_cx = _x + (i mod _cols + 0.5) * _cw;
			_cy = _y + (i div _cols + 0.5) * _ch;
			demo_head(_cx, _cy, _r, make_colour_hsv((i * 47) mod 255, 90, 215));
			draw_set_colour(#3a0d14);
			draw_ellipse(_cx - _r * 0.34, _cy + _r * 0.42 - _r * (0.04 + 0.30 * _o), _cx + _r * 0.34, _cy + _r * 0.42 + _r * (0.04 + 0.30 * _o), false);
			draw_set_colour(c_white);
		}
		demo_text(_x, _y + _h - _size * 2, "lipsync_opening: one number is enough for people far away", _w, _size * 0.95, #a9bccb);
	};
}
