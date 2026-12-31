// From numbers to mouths: a small neural net with three layers. Private. Its numbers are in GMLipSync_weights, made by tools/train/train.py

/// The net: { a, b, c } with a = first seen, and so on. Unpacked once
function __lipsync_net() {
	static _net = undefined;
	if (_net != undefined) return _net;
	var _w = __lipsync_weights(), _b = buffer_base64_decode(_w.data), i, _n = array_length(_w.sizes), _s;
	_net = { look: _w.look, one: _w.one, two: _w.two, parts: [] };
	buffer_seek(_b, buffer_seek_start, 0);
	for (i = 0; i < _n; i++) {
		_s = array_create(_w.sizes[i], 0);
		for (var j = 0; j < _w.sizes[i]; j++) _s[j] = buffer_read(_b, buffer_s8) * _w.scales[i];
		array_push(_net.parts, _s);
	}
	buffer_delete(_b);
	return _net;
}

/// First layer: one frame alone. It is kept, because 9 later answers need it
function __lipsync_first(_net, _band) {
	var _n = _net.one, _w = _net.parts[0], _add = _net.parts[1], _r = array_create(_n, 0), i, j, _v, k = 0;
	for (i = 0; i < _n; i++) {
		_v = _add[i];
		for (j = 0; j < __LIPSYNC_BANDS; j++) {
			_v += _w[k] * _band[j];
			k++;
		}
		_r[i] = _v > 0 ? _v : 0;
	}
	return _r;
}

/// The other layers: the 15 mouths of a frame, as shares that add up to 1. _end: the last frame that exists. Writes to _out from _to on
function __lipsync_answer(_ear, _frame, _end, _out, _to) {
	static _net = __lipsync_net();
	static _mid = array_create(_net.two, 0);
	var _look = _net.look, _one = _net.one, _two = _net.two, _w = _net.parts[2], _add = _net.parts[3], i, j, k, _n = array_length(_look), _l, _v, _m = _mid, _in = [], _sum = 0, _top = -999;
	for (i = 0; i < _n; i++) {
		_l = _ear.seen[clamp(_frame + _look[i], 0, _end) mod __LIPSYNC_KEEP];
		for (j = 0; j < _one; j++) if (_l[j] > 0) array_push(_in, i * _one + j, _l[j]);    // about half of them are 0
	}
	_n = array_length(_in);
	for (i = 0; i < _two; i++) {
		_v = _add[i];
		k = i * _one * array_length(_look);
		for (j = 0; j < _n; j += 2) _v += _w[k + _in[j]] * _in[j + 1];
		_m[@ i] = _v > 0 ? _v : 0;
	}
	_w = _net.parts[4];
	_add = _net.parts[5];
	k = 0;
	for (i = 0; i < 15; i++) {
		_v = _add[i];
		for (j = 0; j < _two; j++) {
			_v += _w[k] * _m[j];
			k++;
		}
		_out[@ _to + i] = _v;
		if (_v > _top) _top = _v;
	}
	for (i = 0; i < 15; i++) {
		_v = exp(_out[_to + i] - _top);
		_out[@ _to + i] = _v;
		_sum += _v;
	}
	for (i = 0; i < 15; i++) _out[@ _to + i] /= _sum;
}
