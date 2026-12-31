// From the 15 mouths to the ones a game has drawn. Private: the game uses lipsync_convert, lipsync_names and lipsync_cues.

/// The sets: { names, rows }. rows[mouth] is a list of number of the shape, share, number, share...
function __lipsync_set(_set) {
	static _sets = undefined;
	if (_sets == undefined) {
		_sets = [];
		// sil PP FF TH DD kk CH SS nn RR aa E ih oh ou
		_sets[LIPSYNC_SOUNDS] = { names: ["sil", "PP", "FF", "TH", "DD", "kk", "CH", "SS", "nn", "RR", "aa", "E", "ih", "oh", "ou"], sum: true, rows: [] };
		for (var i = 0; i < 15; i++) _sets[LIPSYNC_SOUNDS].rows[i] = [i, 1];
		_sets[LIPSYNC_CARTOON] = { names: ["A", "B", "C", "D", "E", "F", "G", "H", "X"], sum: true, rows: [
			[8, 1], [0, 1], [6, 1], [1, 0.5, 7, 0.5], [1, 1], [1, 1], [1, 0.4, 5, 0.6], [1, 1], [1, 0.6, 7, 0.4], [4, 1], [3, 1], [2, 1], [1, 0.7, 2, 0.3], [4, 1], [5, 1]] };
		_sets[LIPSYNC_CLASSIC] = { names: ["rest", "AI", "E", "O", "U", "FV", "L", "MBP", "WQ", "etc"], sum: true, rows: [
			[0, 1], [7, 1], [5, 1], [6, 0.6, 9, 0.4], [9, 1], [9, 1], [9, 0.7, 8, 0.3], [9, 1], [6, 0.5, 9, 0.5], [9, 0.5, 8, 0.5], [1, 1], [2, 1], [2, 0.7, 9, 0.3], [3, 1], [4, 0.6, 8, 0.4]] };
		_sets[LIPSYNC_VOWELS] = { names: ["A", "I", "U", "E", "O"], sum: false, rows: [
			[], [], [2, 0.15], [3, 0.25], [1, 0.25, 3, 0.1], [3, 0.3], [2, 0.4, 1, 0.1], [1, 0.4], [3, 0.25], [4, 0.25, 2, 0.25], [0, 1], [3, 1], [1, 1], [4, 1], [2, 1]] };
		_sets[LIPSYNC_FACE] = { names: ["jawOpen", "mouthClose", "mouthFunnel", "mouthPucker", "mouthSmileLeft", "mouthSmileRight", "mouthStretchLeft", "mouthStretchRight", "mouthRollLower", "mouthRollUpper", "mouthPressLeft", "mouthPressRight", "mouthUpperUpLeft", "mouthUpperUpRight", "mouthLowerDownLeft", "mouthLowerDownRight", "tongueOut"], sum: false, rows: [
			[],
			[8, 0.35, 9, 0.3, 10, 0.45, 11, 0.45],
			[0, 0.06, 8, 0.65, 12, 0.35, 13, 0.35],
			[0, 0.15, 16, 0.25, 12, 0.2, 13, 0.2, 14, 0.25, 15, 0.25],
			[0, 0.12, 6, 0.2, 7, 0.2, 12, 0.2, 13, 0.2, 14, 0.3, 15, 0.3],
			[0, 0.2, 6, 0.15, 7, 0.15, 12, 0.15, 13, 0.15, 14, 0.2, 15, 0.2],
			[0, 0.1, 2, 0.65, 3, 0.25, 12, 0.2, 13, 0.2, 14, 0.3, 15, 0.3],
			[0, 0.05, 4, 0.2, 5, 0.2, 6, 0.35, 7, 0.35, 12, 0.25, 13, 0.25, 14, 0.4, 15, 0.4],
			[0, 0.18, 6, 0.12, 7, 0.12, 12, 0.15, 13, 0.15, 14, 0.2, 15, 0.2],
			[0, 0.15, 2, 0.4, 3, 0.3, 14, 0.15, 15, 0.15],
			[0, 0.7, 12, 0.2, 13, 0.2, 14, 0.3, 15, 0.3],
			[0, 0.4, 4, 0.2, 5, 0.2, 6, 0.3, 7, 0.3, 12, 0.2, 13, 0.2, 14, 0.3, 15, 0.3],
			[0, 0.2, 4, 0.4, 5, 0.4, 6, 0.4, 7, 0.4, 12, 0.15, 13, 0.15, 14, 0.2, 15, 0.2],
			[0, 0.5, 2, 0.6, 3, 0.2],
			[0, 0.2, 2, 0.25, 3, 0.85]] };
	}
	return (is_numeric(_set) && _set >= 0 && _set < array_length(_sets) && _set == floor(_set)) ? _sets[_set] : undefined;
}

/// The shares of a set from the shares of the 15 mouths, which start at _at
function __lipsync_to_set(_def, _shares, _at) {
	var _r = array_create(array_length(_def.names), 0), i, j, _row, _v;
	for (i = 0; i < 15; i++) {
		_v = _shares[_at + i];
		if (_v < 0.002) continue;
		_row = _def.rows[i];
		for (j = 0; j < array_length(_row); j += 2) _r[_row[j]] += _v * _row[j + 1];
	}
	return _r;
}

/// What shows clearly but is hard to hear counts more: lips that meet (P, B, M), teeth on the lip (F, V) and round lips (OO)
function __lipsync_more() {
	static _more = [1, 2, 1.5, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1.5];
	return _more;
}

/// Makes a mouth out of answers: softer from step to step. _raw and the result: 15 shares for each step
function __lipsync_smooth(_raw, _n) {
	var _more = __lipsync_more(), _r = array_create(_n * 15, 0), t, i, _a, _b, _c, _v, _sum;
	for (t = 0; t < _n; t++) {
		_a = max(0, t - 1) * 15;
		_b = t * 15;
		_c = min(_n - 1, t + 1) * 15;
		_sum = 0;
		for (i = 0; i < 15; i++) {
			_v = (_raw[_a + i] + 2 * _raw[_b + i] + _raw[_c + i]) * _more[i];
			_r[_b + i] = _v;
			_sum += _v;
		}
		if (_sum > 0) for (i = 0; i < 15; i++) _r[_b + i] /= _sum;
	}
	return _r;
}

/// Which shape at which time, for pictures: the most likely way through the recording in which each shape stays 3 steps (60 ms) or
/// longer. Gives [start step, shape, start, shape...]
function __lipsync_choose(_def, _shares, _n) {
	var _k = array_length(_def.names), t, i, _w, _top, _v, _r = [], _was = -1, _path = array_create(_n, 0), _way = array_create(_n * _k, 0), _at, _s;
	// a shape is new, a step old, or older. Only from an old one can a new one follow
	var _new = array_create(_k, -2000000), _next = array_create(_k, -2000000), _old = array_create(_k, -1000000), _keep;
	for (t = 0; t < _n; t++) {
		_w = __lipsync_to_set(_def, _shares, t * 15);
		_top = 0;
		for (i = 1; i < _k; i++) if (_old[i] > _old[_top]) _top = i;
		_v = t == 0 ? 0 : _old[_top] - 0.8;     // the price of a change; the first shape is new too
		for (i = 0; i < _k; i++) {
			_s = ln(_w[i] + 0.02);
			_keep = _old[i] >= _next[i];
			_at = t * _k + i;
			_way[_at] = _top * 2 + _keep;
			_old[i] = (_keep ? _old[i] : _next[i]) + _s;
			_next[i] = _new[i] + _s;
			_new[i] = _v + _s;
		}
	}
	i = 0;
	for (t = 1; t < _k; t++) if (_old[t] > _old[i]) i = t;
	_s = 2;                        // how old the shape is on the way back
	for (t = _n - 1; t >= 0; t--) {
		_path[t] = i;
		_at = _way[t * _k + i];
		if (_s == 2) {
			if (_at mod 2 == 0) _s = 1;
		}
		else if (_s == 1) _s = 0;
		else {
			i = _at div 2;
			_s = 2;
		}
	}
	for (t = 0; t < _n; t++) {
		if (_path[t] != _was) array_push(_r, t, _path[t]);
		_was = _path[t];
	}
	return _r;
}
