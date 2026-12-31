// The text hint: from letters to mouths, and where in the recording each of them is. Private.
// One letter stands for each mouth: p PP, f FF, t TH, d DD, k kk, c CH, s SS, n nn, r RR, a aa, e E, i ih, o oh, u ou, and _ for a rest.

#macro __LIPSYNC_LETTERS "_pftdkcsnraeiou"

/// The mouths of a text: a string of the letters above, with a space between words and "_" for a comma or full stop
function __lipsync_spell(_text, _language) {
	var i, _n, _c, _k, _word = "", _r = "";
	_text = string_lower(string(_text)) + " ";
	_n = string_length(_text);
	for (i = 1; i <= _n; i++) {
		_c = string_char_at(_text, i);
		if (_c == "") break;
		_k = ord(_c);
		if (_c == "’" || _c == "'") continue;
		if ((_k >= 97 && _k <= 122) || _k >= 170) {
			if (_c != "–" && _c != "—" && _c != "…" && _c != "“" && _c != "”" && _c != "«" && _c != "»" && _c != "¿" && _c != "¡") {
				_word += _c;
				continue;
			}
		}
		if (_word != "") {
			if (_r != "" && !__lipsync_ends(_r, "_")) _r += " ";
			_r += _language == "en" ? __lipsync_english(_word) : __lipsync_other(_word, _language);
			_word = "";
		}
		if (string_pos(_c, ".,;:!?…—\n") > 0 && _r != "" && !__lipsync_ends(_r, "_")) _r += "_";
	}
	while (__lipsync_ends(_r, "_") || __lipsync_ends(_r, " ")) _r = string_delete(_r, string_length(_r), 1);
	return _r;
}

function __lipsync_ends(_t, _c) { return _t != "" && string_char_at(_t, string_length(_t)) == _c; }

/// Leaves out a mouth that comes twice in a row
function __lipsync_once(_t) {
	var _r = "", _was = "", i, _c, _n = string_length(_t);
	for (i = 1; i <= _n; i++) {
		_c = string_char_at(_t, i);
		if (_c != _was) _r += _c;
		_was = _c;
	}
	return _r;
}

/// English: rules learned from a dictionary, the longest one that fits
function __lipsync_english(_word) {
	static _rules = undefined;
	if (_rules == undefined) {
		_rules = {};
		var _all = string_split(__lipsync_english_rules(), " "), _p, _q;
		for (var w = 0; w < array_length(_all); w++) {
			_p = string_pos(":", _all[w]);
			_rules[$ "r" + string_copy(_all[w], 1, _p - 1)] = string_delete(_all[w], 1, _p);
		}
		// very common words that keep to no rule
		_all = string_split("the:ta of:of was:uas one:uan two:du who:u are:ar were:uer have:haf said:sed you:iu your:ior people:pipan could:kud would:ud should:cud some:sap come:kap once:uans again:agen says:ses does:das done:dan gone:gon eye:ai eyes:ais woman:upan women:ipen friend:frend heart:ard though:tou through:tru enough:inaf night:naid they:tei there:ter their:ter where:uer what:uad i:ai my:pai a:a to:du do:du go:gou no:nou so:sou he:i she:ci we:ui me:pi be:pi", " ");
		for (var _x = 0; _x < array_length(_all); _x++) {
			_q = string_split(_all[_x], ":");
			_rules[$ "w" + _q[0]] = string_replace_all(string_replace_all(_q[1], "h", ""), "g", "k");
		}
	}
	var i, _n = string_length(_word), _r = _rules[$ "w" + _word], _in = "^" + _word + "$", _c, _b, _a;
	if (_r != undefined) return __lipsync_once(_r);
	_r = "";
	var _was = "?";
	for (i = 2; i <= _n + 1; i++) {
		_c = string_char_at(_in, i);
		_b = string_char_at(_in, i - 1);
		_a = string_char_at(_in, i + 1);
		_c = _rules[$ "r" + _b + _c + _a + (i + 2 <= _n + 2 ? string_char_at(_in, i + 2) : ".")]
			?? _rules[$ "r" + _b + _c + _a]
			?? _rules[$ "r" + _c + _a]
			?? _rules[$ "r" + _c]
			?? __lipsync_letter(_c);
		// a doubled consonant sounds once: when the rules leave out both, it stays (bubble)
		if (_was == "" && _b == string_char_at(_in, i) && string_pos(string_char_at(_c + "a", 1), "aeiou") > 0 && string_pos(__lipsync_letter(_b), "aeiou") == 0) _c = __lipsync_letter(_b) + _c;
		_was = _c;
		_r += _c;
	}
	return __lipsync_once(_r);
}

/// One letter alone, in most languages that write one letter for one sound: Latin with its accents, Greek, Cyrillic, Japanese kana
function __lipsync_letter(_c) {
	static _table = undefined;
	if (_table == undefined) {
		_table = {};
		var _rows = [
			"p", "bpmбпмβπμ", "f", "fvwфвφ", "t", "þðθδ", "d", "dtďťдтτđ", "k", "cgkqxjķğкгхκγχ", "c", "çčšžćśźżşșшжчщц", "s", "szсзσςζξ",
			"n", "lnñńňłнлλνņļ", "r", "rřрρ", "a", "aàáâãäåāăąаяα", "e", "eèéêëēęěеэєε", "i", "iyìíîïīıýÿийыіїηιυ", "o", "oòóôõöøōőоёοωœ", "u", "uùúûüūůűуюў",
			"a", "あかさたなはまやらわがざだばぱアカサタナハマヤラワガザダバパぁァ", "i", "いきしちにひみりぎじびぴイキシチニヒミリギジビピぃィ", "u", "うくすつぬふむゆるぐずぶぷウクスツヌフムユルグズブプぅゅゥュ",
			"e", "えけせてねへめれげぜでべぺエケセテネヘメレゲゼデベペぇェ", "o", "おこそとのほもよろをごぞどぼぽオコソトノホモヨロヲゴゾドボポぉょォョ", "n", "んン"
		], r, i;
		for (r = 0; r < array_length(_rows); r += 2) for (i = 1; i <= string_length(_rows[r + 1]); i++) _table[$ "l" + string_char_at(_rows[r + 1], i)] = _rows[r];
	}
	return _table[$ "l" + _c] ?? "";
}

/// Other languages: Spanish with its rules, everything else letter by letter with the pairs that most of them share
function __lipsync_other(_word, _language) {
	var _r = "", i = 1, _n = string_length(_word), _c, _d, _soft, _spanish = _language == "es";
	while (i <= _n) {
		_c = string_char_at(_word, i);
		_d = i < _n ? string_char_at(_word, i + 1) : "";
		_soft = _d == "e" || _d == "i" || _d == "é" || _d == "í";
		i++;
		if (_c == "h") continue;
		if (_d == "h" && (_c == "c" || _c == "s")) {
			_r += "c";
			i++;
			continue;
		}
		if (_c == "s" && _d == "c" && string_char_at(_word, i + 1) == "h") {
			_r += "c";
			i += 2;
			continue;
		}
		if (_c == "q" && _d == "u") {
			_r += "k";
			i++;
			continue;
		}
		if (_c == "g" && _d == "u" && i < _n && string_pos(string_char_at(_word, i + 1), "eiéí") > 0) {
			_r += "k";
			i++;
			continue;
		}
		if (_spanish) {
			if (_c == "l" && _d == "l") {
				_r += "i";
				i++;
				continue;
			}
			if (_c == "z" || (_c == "c" && _soft)) {
				_r += "t";
				continue;
			}
			if (_c == "v") {
				_r += "p";
				continue;
			}
		} else if (_c == "c" && _soft) {
			_r += _language == "it" ? "c" : "s";
			continue;
		}
		if (_c == "x") _r += "ks";
		else _r += __lipsync_letter(_c);
	}
	return __lipsync_once(_r);
}

/// Finds out where each mouth of the text is, and lets that decide together with what was heard.
/// _shares: 15 numbers for each of _n steps, changed in place. Gives how well they agree, 0 to 1
function __lipsync_align(_shares, _n, _spelled) {
	var _m = 0, i, s, _c, _len = string_length(_spelled), _kinds = [0], _free = [1], _k, _v, _good, _best, _from;
	// the states: a rest at the start, after each word and at the end that may be left out, and the mouths between them
	for (i = 1; i <= _len; i++) {
		_c = string_char_at(_spelled, i);
		if (_c == " " || _c == "_") {
			array_push(_kinds, 0);
			array_push(_free, 1);
		} else {
			_k = string_pos(_c, __LIPSYNC_LETTERS) - 1;
			if (_k < 1) continue;
			array_push(_kinds, _k);
			array_push(_free, 0);
		}
	}
	array_push(_kinds, 0);
	array_push(_free, 1);
	_m = array_length(_kinds);
	if (_m < 3 || _n < 2) return 0;
	// the best way through: from step to step it stays, goes to the next state, or leaves one out (free for a rest, dear for a mouth)
	var _was = array_create(_m, -1000000), _now = array_create(_m, 0), _way = buffer_create(_n * _m, buffer_fixed, 1), _logs = array_create(15, 0), t, _low, _high, _slack = max(40, _m * 0.35);
	_was[0] = 0;
	_was[1] = -0.5;
	for (t = 0; t < _n; t++) {
		for (i = 0; i < 15; i++) _logs[i] = ln(_shares[t * 15 + i] * 0.94 + 0.004);
		_low = max(0, floor(t / _n * _m - _slack));
		_high = min(_m - 1, ceil(t / _n * _m + _slack));
		for (s = 0; s < _m; s++) _now[s] = -1000000;
		for (s = _low; s <= _high; s++) {
			_best = _was[s];
			_from = 0;
			if (s > 0 && t > 0) {
				_v = _was[s - 1];
				if (_v > _best) {
					_best = _v;
					_from = 1;
				}
				if (s > 1) {
					_v = _was[s - 2] - (_free[s - 1] ? 0 : 3.5);
					if (_v > _best) {
						_best = _v;
						_from = 2;
					}
				}
			}
			_now[s] = _best + _logs[_kinds[s]];
			buffer_poke(_way, t * _m + s, buffer_u8, _from);
		}
		_v = _was;
		_was = _now;
		_now = _v;
	}
	s = _was[_m - 1] >= _was[_m - 2] ? _m - 1 : _m - 2;
	if (_was[s] < -900000) {
		buffer_delete(_way);
		return 0;
	}
	_good = 0;
	var _seen = 0, _weight, _path = array_create(_n, 0);
	for (t = _n - 1; t >= 0; t--) {
		_k = _kinds[s];
		_path[t] = _k;
		if (_k > 0) {
			_good += _shares[t * 15 + _k];
			_seen++;
		}
		s = max(0, s - buffer_peek(_way, t * _m + s, buffer_u8));
	}
	buffer_delete(_way);
	_good = _seen > 0 ? _good / _seen : 0;
	// a text that doesn't belong to the recording has little to say
	_weight = clamp((_good - 0.12) / 0.2, 0, 1) * 0.65;
	for (t = 0; t < _n; t++) {
		for (i = 0; i < 15; i++) _shares[@ t * 15 + i] *= 1 - _weight;
		_shares[@ t * 15 + _path[t]] += _weight;
	}
	return _good;
}
