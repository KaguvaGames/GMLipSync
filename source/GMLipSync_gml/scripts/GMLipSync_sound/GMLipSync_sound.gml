// From sound to numbers: 18 bands of loudness, 100 times a second. Private: the game uses the functions in GMLipSync.
// The way is the same for a whole recording and for a live one, sample by sample, so both give the same mouth.
// tools/train/feat.py does the same in Python, and the self-test compares the two.

#macro __LIPSYNC_BANDS 18
#macro __LIPSYNC_HOP 160       // 10 ms at 16000 samples a second
#macro __LIPSYNC_KEEP 32       // frames that are remembered; the net looks from 9 back to 6 ahead

/// What the Fourier transform and the bands need, made once
function __lipsync_tables() {
	static _t = undefined;
	if (_t != undefined) return _t;
	var i, j, k, _n = 128, _bit, _v, _sum, _lo, _hi, _hz = [], _w, _list;
	_t = { window: array_create(256), swap: array_create(_n), co: array_create(128), si: array_create(128), first: [], last: [], weights: [] };
	for (i = 0; i < 256; i++) _t.window[i] = 0.54 - 0.46 * cos(2 * pi * i / 255);
	for (i = 0; i < _n; i++) {
		_v = 0;
		for (_bit = 0; _bit < 7; _bit++) if (i & (1 << _bit)) _v |= 64 >> _bit;
		_t.swap[i] = _v * 2;
	}
	for (i = 0; i < 128; i++) {
		_t.co[i] = cos(2 * pi * i / 256);
		_t.si[i] = -sin(2 * pi * i / 256);
	}
	// bands: triangles, evenly spaced on the scale of the ear (mel) from 80 to 7600 Hz
	_lo = 2595 * log10(1 + 80 / 700);
	_hi = 2595 * log10(1 + 7600 / 700);
	for (i = 0; i < __LIPSYNC_BANDS + 2; i++) _hz[i] = 700 * (power(10, (_lo + (_hi - _lo) * i / (__LIPSYNC_BANDS + 1)) / 2595) - 1) / 16000 * 256;
	for (i = 0; i < __LIPSYNC_BANDS; i++) {
		_list = [];
		_sum = 0;
		_t.first[i] = ceil(_hz[i]);
		_t.last[i] = floor(_hz[i + 2]);
		for (k = _t.first[i]; k <= _t.last[i]; k++) {
			_w = max(0, min((k - _hz[i]) / (_hz[i + 1] - _hz[i]), (_hz[i + 2] - k) / (_hz[i + 2] - _hz[i + 1])));
			array_push(_list, _w);
			_sum += _w;
		}
		for (j = 0; j < array_length(_list); j++) _list[j] /= _sum;
		_t.weights[i] = _list;
	}
	return _t;
}

/// Hears a sound of any rate, sample by sample. Every 10 ms there is a new frame in the ring "seen": the first layer of the net, already worked out
function __LipsyncEar(_rate) constructor {
	step = _rate / 16000;                 // samples of the game for one of ours
	sum = 0;
	fill = 0;
	before = 0;                           // the last sample
	last = 0;                             // the last one of ours
	ring = array_create(256, 0);
	heard = 0;                            // our samples so far
	frames = 0;                           // whole frames so far
	due = 208;                            // the next frame is ready at this sample
	loudest = -4;                         // of the last seconds, a logarithm
	seen = array_create(__LIPSYNC_KEEP, undefined);
	tops = array_create(__LIPSYNC_KEEP, -16);
	re = array_create(128, 0);
	im = array_create(128, 0);
	bands = array_create(__LIPSYNC_BANDS, 0);

	/// one sample, -1 to 1
	static take = function(_s) {
		if (step >= 1) {
			var _need = step - fill;
			if (_need > 1) {
				sum += _s;
				fill++;
				return;
			}
			var _v = (sum + _s * _need) / step;
			fill = 1 - _need;
			sum = _s * fill;
			ring[heard & 255] = _v - 0.95 * last;
			last = _v;
			heard++;
			if (heard == due) hear();
			return;
		}
		while (fill < 1) {
			var _w = before + (_s - before) * fill;
			ring[heard & 255] = _w - 0.95 * last;
			last = _w;
			heard++;
			if (heard == due) hear();
			fill += step;
		}
		fill -= 1;
		before = _s;
	};

	/// silence until there are so many frames: the end of a recording
	static flush = function(_frames) {
		while (frames < _frames) {
			ring[heard & 255] = -0.95 * last;
			last = 0;
			heard++;
			if (heard == due) hear();
		}
	};

	static hear = function() {
		static _t = __lipsync_tables();
		static _net = __lipsync_net();
		var _re = re, _im = im, _ring = ring, _win = _t.window, _swap = _t.swap, _co = _t.co, _si = _t.si, _from = heard, i, j, k, _a, _b, _c, _s, _half, _turn, _x, _y, _m, _n;
		due += __LIPSYNC_HOP;
		// 256 samples as 128 pairs, in the order of the transform
		for (i = 0; i < 128; i++) {
			j = _swap[i];
			_re[@ i] = _ring[(_from + j) & 255] * _win[j];
			_im[@ i] = _ring[(_from + j + 1) & 255] * _win[j + 1];
		}
		// the first round needs no turning
		for (i = 0; i < 128; i += 2) {
			_x = _re[i + 1];
			_y = _im[i + 1];
			_a = _re[i];
			_b = _im[i];
			_re[@ i] = _a + _x;
			_im[@ i] = _b + _y;
			_re[@ i + 1] = _a - _x;
			_im[@ i + 1] = _b - _y;
		}
		for (_half = 2; _half < 128; _half *= 2) {
			_turn = 128 div _half;
			for (j = 0; j < _half; j++) {
				_c = _co[j * _turn];
				_s = _si[j * _turn];
				for (i = j; i < 128; i += _half * 2) {
					k = i + _half;
					_a = _re[k];
					_b = _im[k];
					_x = _a * _c - _b * _s;
					_y = _a * _s + _b * _c;
					_a = _re[i];
					_b = _im[i];
					_re[@ k] = _a - _x;
					_im[@ k] = _b - _y;
					_re[@ i] = _a + _x;
					_im[@ i] = _b + _y;
				}
			}
		}
		// the strength of each of the 18 bands
		var _band = bands, _top = -99, _w, _sum, _p = array_create(128, 0);
		for (k = 1; k < 122; k++) {
			_a = (_re[k] + _re[128 - k]) * 0.5;
			_b = (_im[k] - _im[128 - k]) * 0.5;
			_x = (_im[k] + _im[128 - k]) * 0.5;
			_y = (_re[128 - k] - _re[k]) * 0.5;
			_c = _a + _x * _co[k] - _y * _si[k];
			_s = _b + _x * _si[k] + _y * _co[k];
			_p[k] = _c * _c + _s * _s;
		}
		for (i = 0; i < __LIPSYNC_BANDS; i++) {
			_w = _t.weights[i];
			_n = array_length(_w);
			_m = _t.first[i];
			_sum = 0.0000001;
			for (j = 0; j < _n; j++) _sum += _w[j] * _p[_m + j];
			_sum = ln(_sum);
			_band[@ i] = _sum;
			if (_sum > _top) _top = _sum;
		}
		// loud and quiet voices look the same after this
		loudest = max(_top, loudest - 0.01, -4);
		for (i = 0; i < __LIPSYNC_BANDS; i++) _band[@ i] = clamp((_band[i] - loudest) / 4 + 1, -2, 2);
		i = frames mod __LIPSYNC_KEEP;
		tops[i] = _top;
		seen[i] = __lipsync_first(_net, _band);
		frames++;
	};
}

/// The loudness of a frame as a number from 0 to 1, for how far the mouth opens
function __lipsync_open(_level, _loudest) { return clamp(1 + (_level - _loudest) / 7, 0, 1); }

/// Finds the sound in a WAV file. Gives { rate, channels, format, offset, bytes } or undefined. format: "s16", "u8", "s24", "s32" or "f32"
function __lipsync_wav(_b) {
	var _size = buffer_get_size(_b), _at = 12, _id, _n, _kind = 0, _bits = 0, _r = undefined, _limit = 1000;
	if (_size < 44 || buffer_peek(_b, 0, buffer_u32) != 0x46464952 || buffer_peek(_b, 8, buffer_u32) != 0x45564157) return undefined;
	while (_at + 8 <= _size && _limit > 0) {
		_limit--;
		_id = buffer_peek(_b, _at, buffer_u32);
		_n = buffer_peek(_b, _at + 4, buffer_u32);
		_at += 8;
		if (_id == 0x20746d66 && _at + 16 <= _size) {
			_kind = buffer_peek(_b, _at, buffer_u16);
			_r = { rate: buffer_peek(_b, _at + 4, buffer_u32), channels: buffer_peek(_b, _at + 2, buffer_u16), format: "", offset: 0, bytes: 0 };
			_bits = buffer_peek(_b, _at + 14, buffer_u16);
			if (_kind == 0xFFFE && _n >= 26 && _at + 26 <= _size) _kind = buffer_peek(_b, _at + 24, buffer_u16);
			if (_kind == 1) _r.format = _bits == 8 ? "u8" : "s" + string(_bits);
			if (_kind == 3 && _bits == 32) _r.format = "f32";
		} else if (_id == 0x61746164) {
			if (_r == undefined) return undefined;
			_r.offset = _at;
			_r.bytes = min(_n, _size - _at);    // files that were written while recording say 0xFFFFFFFF
			return _r;
		}
		_at += _n + (_n & 1);
	}
	return undefined;
}

/// Bytes of one number of a format, 0 when it isn't one
function __lipsync_width(_format) {
	switch (_format) {
		case "u8": return 1;
		case "s16": return 2;
		case "s24": return 3;
		case "s32": case "f32": return 4;
	}
	return 0;
}

/// Gives sound from a buffer to an ear: _count samples of all channels together, from byte _at on. The channels are mixed
function __lipsync_feed(_ear, _b, _at, _count, _channels, _format) {
	var i, c, _v, _w = __lipsync_width(_format), _scale = 1 / _channels, _type = buffer_s16;
	if (_format == "f32") _type = buffer_f32;
	else if (_format == "u8") {
		_type = buffer_u8;
		_scale /= 128;
	} else if (_format == "s32") {
		_type = buffer_s32;
		_scale /= 2147483648;
	} else _scale /= 32768;
	if (_format == "s24") {
		for (i = 0; i < _count; i++) {
			_v = 0;
			for (c = 0; c < _channels; c++) {
				_v += buffer_peek(_b, _at + 1, buffer_s16);
				_at += 3;
			}
			_ear.take(_v * _scale);
		}
		return;
	}
	var _less = _format == "u8" ? _channels * 128 : 0;
	if (_channels == 1) {
		for (i = 0; i < _count; i++) {
			_v = buffer_peek(_b, _at, _type) - _less;
			_at += _w;
			_ear.take(_v == _v ? clamp(_v * _scale, -4, 4) : 0);
		}
		return;
	}
	for (i = 0; i < _count; i++) {
		_v = -_less;
		for (c = 0; c < _channels; c++) {
			_v += buffer_peek(_b, _at, _type);
			_at += _w;
		}
		_ear.take(_v == _v ? clamp(_v * _scale, -4, 4) : 0);
	}
}
