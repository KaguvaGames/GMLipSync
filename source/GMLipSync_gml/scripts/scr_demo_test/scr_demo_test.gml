// The self-test. datafiles/test holds three recordings of computer voices the net never heard while it learned, with what Python says about them.

function t_ok(_ok, _text) {
	with (obj_demo_test) {
		if (_ok) passed++;
		else {
			failed++;
			t_log("FAIL " + stage_name + ": " + _text);
		}
	}
	return _ok;
}

function t_is(_got, _want, _text) {
	return t_ok(typeof(_got) == typeof(_want) || (is_numeric(_got) && is_numeric(_want)) ? (is_array(_want) ? array_equals(_got, _want) : _got == _want) : false, $"{_text}: {_got} instead of {_want}");
}

function t_near(_got, _want, _by, _text) { return t_ok(is_numeric(_got) && abs(_got - _want) <= _by, $"{_text}: {_got} instead of {_want}"); }

function t_log(_text) {
	show_debug_message("[GMLipSync autotest] " + _text);
	with (obj_demo_test) lines += _text + "\n";
}

function t_post(_name, _body) {
	var _m = ds_map_create();
	_m[? "Content-Type"] = "text/plain";
	http_request("save?name=" + _name, "POST", _m, _body);
	ds_map_destroy(_m);
}

function t_read(_file) {
	var _b = buffer_load(_file), _text = buffer_read(_b, buffer_text);
	buffer_delete(_b);
	return _text;
}

/// The net's own answers for a buffer, before the text and the smoothing
function t_raw(_b, _rate = 0, _channels = 1, _format = "s16") {
	var _t = lipsync_make(_b, "", "", _rate, _channels, _format), _j;
	if (_t == undefined) return [];
	_j = _t.job;
	lipsync_finish(_t);
	return _j.raw;
}

function t_biggest(_a, _at) {
	var _r = 0;
	for (var i = 1; i < 15; i++) if (_a[_at + i] > _a[_at + _r]) _r = i;
	return _r;
}

/// The largest difference between two lists
function t_apart(_a, _b, _n) {
	var _r = 0;
	for (var i = 0; i < _n; i++) _r = max(_r, abs(_a[i] - _b[i]));
	return _r;
}

// ------------------------------------------------------------------ against Python

function t_same() {
	var _names = ["joe", "vctk", "carlfm"], v, i, k, _b, _o, _raw, _far, _right, _n, _open, _t, _hit, _all, _w, _want;
	for (v = 0; v < 3; v++) {
		_b = buffer_load("test/" + _names[v] + ".wav");
		_o = json_parse(t_read("test/" + _names[v] + ".json"));
		_raw = t_raw(_b);
		_far = 0;
		for (i = 0; i < array_length(_o.shares); i++) for (k = 0; k < 15; k++) _far = max(_far, abs(_raw[i * 15 + k] - _o.shares[i][k]));
		t_ok(_far < 0.002, $"{_names[v]}: the same shares as Python, the largest difference is {_far}");
		// how often is it right?
		_n = min(array_length(_raw) / 15, string_length(_o.labels));
		_right = 0;
		for (i = 0; i < _n; i++) if (t_biggest(_raw, i * 15) == string_pos(string_char_at(_o.labels, i + 1), __LIPSYNC_LETTERS) - 1) _right++;
		t_log($"   {_names[v]}: {string_format(_right / _n * 100, 0, 1)}% of {_n} moments have the right one of 15 mouths, before the text");
		t_ok(_right / _n > (v == 2 ? 0.2 : 0.35), "right often enough");
		// lips that meet, as the eye sees them: is there a closed mouth near each P, B and M?
		_t = lipsync_make(_b);
		lipsync_finish(_t);
		_hit = 0;
		_all = 0;
		for (i = 1; i < _n - 1; i++) if (string_char_at(_o.labels, i + 1) == "p" && string_char_at(_o.labels, i) != "p") {
			_all++;
			_w = 0;
			for (k = max(0, i - 2); k < min(_n, i + 6); k++) _w = max(_w, _t.shares[k * 15 + 1]);
			if (_w > 0.3) _hit++;
		}
		t_log($"   {_names[v]}: the lips close for {_hit} of {_all} P, B and M");
		buffer_delete(_b);
	}
}

// ------------------------------------------------------------------ sound of all kinds

/// The recording joe in another form
function t_changed(_from, _count, _channels, _format) {
	var _w = __lipsync_width(_format), _b = buffer_create(_count * _w * _channels, buffer_fixed, 1), i, c, _v;
	for (i = 0; i < _count; i++) {
		_v = buffer_peek(_from, 44 + i * 2, buffer_s16);
		for (c = 0; c < _channels; c++) switch (_format) {
			case "s16": buffer_write(_b, buffer_s16, _v); break;
			case "u8": buffer_write(_b, buffer_u8, clamp(round(_v / 256) + 128, 0, 255)); break;
			case "s24":
				buffer_write(_b, buffer_u8, 0);
				buffer_write(_b, buffer_s16, _v);
			break;
			case "s32": buffer_write(_b, buffer_s32, _v * 65536); break;
			case "f32": buffer_write(_b, buffer_f32, _v / 32768); break;
		}
	}
	return _b;
}

function t_formats() {
	var _b = buffer_load("test/joe.wav"), _count = 40000, _plain, _is, i, _c, _raw, _n, _good, _formats = [["s16", 2, 0.001], ["s24", 1, 0.001], ["s24", 2, 0.001], ["s32", 1, 0.001], ["f32", 1, 0.001], ["f32", 2, 0.001], ["s16", 6, 0.001], ["u8", 1, 1]];
	_is = t_changed(_b, _count, 1, "s16");
	_plain = t_raw(_is, 16000);
	_n = array_length(_plain);
	t_is(_n, 125 * 15, "2.5 seconds have 125 steps");
	for (i = 0; i < array_length(_formats); i++) {
		_c = t_changed(_b, _count, _formats[i][1], _formats[i][0]);
		_raw = t_raw(_c, 16000, _formats[i][1], _formats[i][0]);
		t_ok(array_length(_raw) == _n && t_apart(_raw, _plain, _n) < _formats[i][2], $"{_formats[i][0]} with {_formats[i][1]} channels: {t_apart(_raw, _plain, _n)}");
		buffer_delete(_c);
	}
	// other rates: made from the same recording, so the mouths must be nearly the same
	var _rates = [8000, 11025, 22050, 24000, 32000, 44100, 48000, 96000], r, _m, _at, _f;
	for (r = 0; r < array_length(_rates); r++) {
		_m = floor(_count * _rates[r] / 16000);
		_c = buffer_create(_m * 2, buffer_fixed, 1);
		for (i = 0; i < _m; i++) {
			_at = min(i * 16000 / _rates[r], _count - 2);
			_f = floor(_at);
			buffer_write(_c, buffer_s16, round(lerp(buffer_peek(_is, _f * 2, buffer_s16), buffer_peek(_is, _f * 2 + 2, buffer_s16), _at - _f)));
		}
		_raw = t_raw(_c, _rates[r]);
		_good = 0;
		for (i = 0; i < min(_n, array_length(_raw)); i += 15) if (t_biggest(_raw, i) == t_biggest(_plain, i)) _good++;
		t_ok(abs(array_length(_raw) - _n) <= 15 && _good / (_n / 15) > (_rates[r] < 16000 ? 0.45 : 0.75), $"{_rates[r]} a second: {round(_good / (_n / 15) * 100)}% the same");
		buffer_delete(_c);
	}
	// WAV files with other things in them
	_c = buffer_create(400, buffer_fixed, 1);
	var _w = function(_c, _t, _v) { buffer_write(_c, _t, _v); };
	_w(_c, buffer_u32, 0x46464952); _w(_c, buffer_u32, 392); _w(_c, buffer_u32, 0x45564157);
	_w(_c, buffer_u32, 0x5453494c); _w(_c, buffer_u32, 3); _w(_c, buffer_u8, 1); _w(_c, buffer_u8, 1); _w(_c, buffer_u8, 1); _w(_c, buffer_u8, 0);
	_w(_c, buffer_u32, 0x20746d66); _w(_c, buffer_u32, 16); _w(_c, buffer_u16, 1); _w(_c, buffer_u16, 2); _w(_c, buffer_u32, 8000); _w(_c, buffer_u32, 16000); _w(_c, buffer_u16, 2); _w(_c, buffer_u16, 8);
	_w(_c, buffer_u32, 0x61746164); _w(_c, buffer_u32, $FFFFFFFF);
	var _found = __lipsync_wav(_c);
	t_ok(_found != undefined && _found.rate == 8000 && _found.channels == 2 && _found.format == "u8" && _found.offset == 56 && _found.bytes == 344, $"a WAV file with a list, an odd length and an unknown end: {_found}");
	buffer_delete(_c);
	buffer_delete(_is);
	buffer_delete(_b);
}

// ------------------------------------------------------------------ bit by bit

function t_pieces() {
	var _b = buffer_load("test/joe.wav"), _bytes = 80000, _live, _other, i, _n, _w, _sum, _rest, _t, _whole, _steps, _far = 0;
	_live = lipsync_live(16000);
	_other = lipsync_live(16000);
	t_is(lipsync_live_weights(_live)[0], 1, "a new listener rests");
	lipsync_live_add(_live, _b, 44, _bytes);
	random_set_seed(5);
	i = 0;
	while (i < _bytes) {
		_n = min(_bytes - i, 2 * irandom_range(1, 900));
		lipsync_live_add(_other, _b, 44 + i, _n);
		i += _n;
	}
	randomise();
	t_ok(t_apart(lipsync_live_weights(_live), lipsync_live_weights(_other), 15) == 0, "pieces of any length give the same mouth");
	t_is(_live.done, _other.done, "and as many of them");
	t_near(_live.done, 122, 1, "steps in 2.5 seconds");
	_sum = 0;
	_w = lipsync_live_weights(_live);
	for (i = 0; i < 15; i++) _sum += _w[i];
	t_near(_sum, 1, 0.03, "the shares add up to 1 (what is below 0.002 is left out)");
	// silence
	_rest = buffer_create(32000, buffer_fixed, 1);
	lipsync_live_add(_live, _rest);
	t_ok(lipsync_live_weights(_live)[0] > 0.8, $"it rests in silence: {lipsync_live_weights(_live)[0]}");
	t_near(lipsync_live_opening(_live), 0, 0.02, "and is closed");
	lipsync_live_clear(_live);
	t_is(lipsync_live_weights(_live)[0], 1, "after clear it rests");
	// a track that is made in small steps is the same as one made at once
	_t = lipsync_make(_b);
	_whole = lipsync_make(_b);
	lipsync_finish(_whole);
	_steps = 0;
	var _last = 0, _grows = true;
	while (!lipsync_work(_t, 0) && _steps < 100000) {
		_steps++;
		if (lipsync_progress(_t) < _last) _grows = false;
		_last = lipsync_progress(_t);
	}
	t_ok(_steps > 100 && _grows, $"small steps: {_steps}");
	t_is(_t.count, _whole.count, "as long");
	t_ok(t_apart(_t.shares, _whole.shares, _t.count * 15) == 0, "small steps give the same track");
	buffer_delete(_rest);
	buffer_delete(_b);
}

// ------------------------------------------------------------------ text

function t_text() {
	var _words = ["hello", "kanou", "question", "kuesdcan", "fish", "fic", "moon", "pun", "people", "pipan", "the", "ta", "shoes", "cus", "bubble", "papan", "thought", "tod", "knife", "naif"], i, _t, _b, _plain, _with, _o, _n, _k, _r0, _r1, _wrong, _bad = 0, _s;
	_s = function(_text, _language = "en") { return __lipsync_spell(_text, _language); };
	t_is(_s("the people of the moon"), "ta pipan of ta pun", "English words");
	t_is(_s("One, two. Three!"), "uan_du_tri", "rests at commas and full stops, none at the end");
	t_is(_s("  "), "", "no words");
	t_is(_s("bubble apple happy hello"), "papan apan api enou", "doubled letters");
	t_is(_s("¿Qué hace el zapato?", "es"), "ke ate en tapado", "Spanish");
	t_is(_s("Llueve chocolate.", "es"), "iuepe cokonade", "Spanish double letters");
	t_is(_s("Ciao, bella", "it"), "ciao_pena", "Italian");
	t_is(_s("Privet, привет", "ru"), "prifed_prifed", "Russian");
	t_is(_s("さくら", "ja"), "aua", "Japanese");
	t_is(lipsync_spell("Moon. Fish"), [1, 14, 8, 0, 2, 12, 6], "mouths of a text") ;
	for (i = 0; i < array_length(_words); i += 2) if (_s(_words[i]) != _words[i + 1]) t_log($"   {_words[i]}: {_s(_words[i])}, a dictionary says {_words[i + 1]}");
	// the text makes it better, and a wrong text does little harm
	_b = buffer_load("test/joe.wav");
	_o = json_parse(t_read("test/joe.json"));
	_n = string_length(_o.labels);
	_plain = lipsync_make(_b);
	lipsync_finish(_plain);
	_with = lipsync_make(_b, _o.text);
	lipsync_finish(_with);
	_wrong = lipsync_make(_b, "Nobody ever said such a thing about potatoes, and nobody will, because the weather was far too good for that.");
	lipsync_finish(_wrong);
	_r0 = 0;
	_r1 = 0;
	for (i = 0; i < min(_n, _plain.count); i++) {
		_k = string_pos(string_char_at(_o.labels, i + 1), __LIPSYNC_LETTERS) - 1;
		if (t_biggest(_plain.shares, i * 15) == _k) _r0++;
		if (t_biggest(_with.shares, i * 15) == _k) _r1++;
		if (t_biggest(_wrong.shares, i * 15) == _k) _bad++;
	}
	t_log($"   joe: {string_format(_r0 / _n * 100, 0, 1)}% right without the text, {string_format(_r1 / _n * 100, 0, 1)}% with it, {string_format(_bad / _n * 100, 0, 1)}% with a wrong one");
	t_log($"   agreement: {string_format(lipsync_agreement(_with), 0, 2)} with the text, {string_format(lipsync_agreement(_wrong), 0, 2)} with a wrong one");
	t_ok(_r1 > _r0 * 1.1, "the text helps");
	t_ok(lipsync_agreement(_with) > lipsync_agreement(_wrong), "the agreement shows which text is right");
	t_is(lipsync_agreement(_plain), 0, "no agreement without a text");
	buffer_delete(_b);
}

// ------------------------------------------------------------------ tracks

function t_tracks() {
	var _t = lipsync_load("voice/plum_1.json"), i, s, _w, _sum, _c, _long, _at, _short = 9, _ok, _v;
	if (!t_ok(_t != undefined, "the track of the demo: " + lipsync_error())) return;
	_long = lipsync_length(_t);
	t_near(_long, demo_voice("plum_1").seconds, 0.001, "as long as the sound");
	_ok = true;
	for (_at = 0; _at < _long; _at += 0.013) {
		_w = lipsync_weights(_t, _at);
		_sum = 0;
		for (i = 0; i < 15; i++) {
			_sum += _w[i];
			if (_w[i] < 0 || _w[i] > 1) _ok = false;
		}
		if (abs(_sum - 1) > 0.05) _ok = false;
		_v = lipsync_opening(_t, _at);
		if (_v < 0 || _v > 1) _ok = false;
	}
	t_ok(_ok, "shares between 0 and 1 that add up to 1");
	t_is(lipsync_weights(_t, -1)[0], 1, "rest before");
	t_is(lipsync_weights(_t, _long + 1)[0], 1, "rest after");
	t_is(lipsync_opening(_t, -1), 0, "closed before");
	for (s = 0; s < 3; s++) {
		_c = lipsync_cues(_t, s);
		t_ok(array_length(_c) > 10, $"set {s}: {array_length(_c)} cues");
		_ok = _c[0].time == 0;
		_sum = 0;
		for (i = 0; i < array_length(_c); i++) {
			if (abs(_c[i].time - _sum) > 0.0001) _ok = false;
			_sum += _c[i].length;
			_short = min(_short, _c[i].length);
			if (lipsync_shape(_t, _c[i].time + _c[i].length / 2, s) != _c[i].shape) _ok = false;
			if (_c[i].name != lipsync_names(s)[_c[i].shape]) _ok = false;
			if (i > 0 && _c[i].shape == _c[i - 1].shape) _ok = false;
		}
		t_ok(_ok, $"set {s}: the cues follow each other, and lipsync_shape says the same");
		t_near(_sum, _long, 0.0001, "and fill the whole time");
	}
	t_ok(_short >= 0.0399, $"the shortest cue has {_short} s");
	t_is(lipsync_shape(_t, -1), 8, "X before");
	t_is(lipsync_shape(_t, 999, LIPSYNC_CLASSIC), 0, "rest after");
	// what the ear knows: bubble, bubble, bubble closes the lips
	_t = lipsync_load("voice/moss_3.json");
	_c = lipsync_cues(_t);
	_sum = 0;
	for (i = 0; i < array_length(_c); i++) if (_c[i].name == "A") _sum++;
	t_ok(_sum >= 5, $"bubble, bubble, bubble: the lips close {_sum} times");
}

function t_saving() {
	var _b = buffer_load("test/vctk.wav"), _t = lipsync_make(_b), _s, _u, i, _bad, _sane = true, _at;
	t_is(lipsync_save(_t), "", "a track that isn't ready can't be saved");
	lipsync_finish(_t);
	_s = lipsync_save(_t);
	_u = lipsync_restore(_s);
	t_ok(_u != undefined && _u.count == _t.count && _u.seconds == _t.seconds, "saved and restored");
	t_ok(t_apart(_t.shares, _u.shares, _t.count * 15) < 0.0021 && t_apart(_t.opens, _u.opens, _t.count) < 0.0021, "with the same mouths");
	t_is(lipsync_save(_u), _s, "saved again: the same text");
	t_log($"   {string_format(_t.seconds, 0, 1)} s of sound: {string_length(_s)} letters");
	random_set_seed(9);
	for (i = 0; i < 300; i++) {
		_at = irandom_range(1, min(string_length(_s), 200));
		_bad = i mod 3 == 0 ? string_copy(_s, 1, _at * 9) : string_delete(_s, _at, irandom_range(1, 4));
		if (i mod 3 == 2) _bad = string_insert(string_char_at("0129{}[],:\"-e", irandom_range(1, 13)), _bad, _at);
		_u = lipsync_restore(_bad);
		if (_u != undefined) {
			_at = lipsync_weights(_u, 0.5, LIPSYNC_FACE);
			lipsync_cues(_u);
			if (array_length(_at) != 17) _sane = false;
		}
	}
	randomise();
	t_ok(_sane, "damaged texts");
	buffer_delete(_b);
}

function t_sets() {
	var s, i, k, _w, _r, _sum, _counts = [15, 9, 10, 5, 17], _names, _ok;
	for (s = 0; s < 5; s++) {
		_names = lipsync_names(s);
		t_is(array_length(_names), _counts[s], $"set {s}");
		_ok = true;
		for (i = 0; i < 15; i++) {
			_w = array_create(15, 0);
			_w[i] = 1;
			_r = lipsync_convert(_w, s);
			_sum = 0;
			for (k = 0; k < array_length(_r); k++) {
				_sum += _r[k];
				if (_r[k] < 0 || _r[k] > 1) _ok = false;
			}
			if (s < 3 && abs(_sum - 1) > 0.0001) _ok = false;
		}
		t_ok(array_length(_r) == _counts[s] && _ok, $"set {s}: shares between 0 and 1");
	}
	_w = array_create(15, 0);
	_w[LIPSYNC_MOUTH.PP] = 1;
	t_is(lipsync_names(LIPSYNC_CARTOON)[lipsync_strongest(lipsync_convert(_w, LIPSYNC_CARTOON))], "A", "P is A");
	t_is(lipsync_names(LIPSYNC_CLASSIC)[lipsync_strongest(lipsync_convert(_w, LIPSYNC_CLASSIC))], "MBP", "P is MBP");
	_w[LIPSYNC_MOUTH.PP] = 0;
	_w[LIPSYNC_MOUTH.OU] = 1;
	t_is(lipsync_names(LIPSYNC_VOWELS)[lipsync_strongest(lipsync_convert(_w, LIPSYNC_VOWELS))], "U", "ou is U");
	t_is(lipsync_names(LIPSYNC_FACE)[lipsync_strongest(lipsync_convert(_w, LIPSYNC_FACE))], "mouthPucker", "ou is a pucker");
	_names = lipsync_names(LIPSYNC_CARTOON);
	_names[0] = "changed";
	t_is(lipsync_names(LIPSYNC_CARTOON)[0], "A", "the names are a copy");
	t_is(lipsync_strongest([]), -1, "nothing");
}

// ------------------------------------------------------------------ wrong calls

function t_wrong() {
	var _b = buffer_create(100, buffer_fixed, 1), _t, _n = NaN, _noise, i, _w, _ok = true;
	var _no = function(_got, _want, _text) {
		var _e = lipsync_error();
		t_ok(_got == _want || (is_array(_got) && is_array(_want) && array_equals(_got, _want)), _text + ": " + string(_got));
		t_ok(_e != "", _text + " says why");
		t_is(lipsync_error(), "", "and then it is forgotten");
	};
	lipsync_error();
	_no(lipsync_make("x"), undefined, "a text for a buffer");
	_no(lipsync_make(-5), undefined, "no such buffer");
	_no(lipsync_make(_b), undefined, "no WAV file");
	_no(lipsync_make(_b, "", "", 16000, 0), undefined, "no channels");
	_no(lipsync_make(_b, "", "", 16000, 1.5), undefined, "one and a half channels");
	_no(lipsync_make(_b, "", "", 100), undefined, "a very low rate");
	_no(lipsync_make(_b, "", "", _n), undefined, "a rate that is no number");
	_no(lipsync_make(_b, "", "", 16000, 1, "mp3"), undefined, "a wrong format");
	_no(lipsync_make(_b, "", "", 16000, 1, "s16", -4), undefined, "before the start");
	_no(lipsync_make(_b, "", "", 16000, 1, "s16", 5000), undefined, "after the end");
	_no(lipsync_make(_b, "", "", 16000), undefined, "hardly any sound");
	_no(lipsync_make_file("nothing.wav"), undefined, "no such file");
	_no(lipsync_load("nothing.json"), undefined, "no such track file");
	_no(lipsync_restore("{}"), undefined, "not a track");
	_no(lipsync_restore(5), undefined, "a number for a track");
	_no(lipsync_restore("{\"lipsync\":2,\"count\":1,\"seconds\":1,\"data\":\"\"}"), undefined, "a newer track");
	_no(lipsync_restore("{\"lipsync\":1,\"count\":99,\"seconds\":1,\"data\":\"AAAA\"}"), undefined, "a track without its data");
	_no(lipsync_weights(undefined, 0), [], "weights of nothing");
	_no(lipsync_weights({}, 0), [], "weights of something else");
	_no(lipsync_shape(5, 0), -1, "the shape of a number");
	_no(lipsync_cues("x"), [], "cues of a text");
	_no(lipsync_opening(undefined, 0), 0, "the opening of nothing");
	_no(lipsync_work(undefined), false, "work on nothing");
	_no(lipsync_live(1), undefined, "a listener with a wrong rate");
	_no(lipsync_live(16000, 0), undefined, "a listener without channels");
	_no(lipsync_live(16000, 1, "ogg"), undefined, "a listener with a wrong format");
	_no(lipsync_live_add(undefined, _b), false, "no listener");
	_no(lipsync_live_add(lipsync_live(), -9), false, "no buffer for the listener");
	_no(lipsync_live_weights(3), [], "a number for a listener");
	_no(lipsync_convert([1, 2], LIPSYNC_CARTOON), [], "too few numbers");
	_no(lipsync_convert(array_create(15, "x"), LIPSYNC_CARTOON), [], "texts for numbers");
	_no(lipsync_names(9), [], "no such set");
	_no(lipsync_names("x"), [], "a text for a set");
	// a track whose buffer goes away
	var _s = buffer_create(64000, buffer_fixed, 1);
	_t = lipsync_make(_s, "", "", 16000);
	lipsync_work(_t, 0);
	_no(lipsync_weights(_t, 0), [], "a track that isn't ready");
	buffer_delete(_s);
	_no(lipsync_work(_t), false, "the buffer was deleted");
	_no(lipsync_work(_t), false, "and the track with it");
	_t = lipsync_make_file("test/joe.wav");
	lipsync_work(_t, 1);
	lipsync_cancel(_t);
	_no(lipsync_work(_t), false, "a track that was cancelled");
	// strange sound: silence, noise, numbers that aren't numbers, far too loud
	_noise = buffer_create(64000, buffer_fixed, 1);
	for (i = 0; i < 4; i++) {
		buffer_seek(_noise, buffer_seek_start, 0);
		repeat (16000) buffer_write(_noise, buffer_f32, i == 0 ? 0 : (i == 1 ? random_range(-1, 1) : (i == 2 ? NaN : 1000000)));
		_t = lipsync_make(_noise, "some words", "en", 16000, 1, "f32");
		lipsync_finish(_t);
		_w = lipsync_weights(_t, 0.5);
		if (!t_ok(array_length(_w) == 15 && _w[0] >= 0 && _w[0] <= 1.0001, $"strange sound {i}: {_w}")) _ok = false;
		if (i == 0) t_ok(_w[0] > 0.9, "silence rests");
	}
	buffer_delete(_noise);
	buffer_delete(_b);
	lipsync_error();
}

/// A phone may refuse a shader that a computer takes
function t_shaders() {
	var _all = [sh_radio, sh_fish, sh_moon, sh_eggs, sh_bones], i;
	for (i = 0; i < array_length(_all); i++) t_ok(shader_is_compiled(_all[i]), $"{shader_get_name(_all[i])} did not compile");
}

function t_speed() {
	var _b = buffer_load("test/joe.wav"), _t, _a, _s, _live, i, _n = 0, _track;
	_track = lipsync_make(_b);
	_a = get_timer();
	lipsync_finish(_track);
	_a = (get_timer() - _a) / 1000;
	_s = lipsync_length(_track);
	t_log($"speed: {string_format(_s, 0, 1)} s of sound in {round(_a)} ms: {string_format(_a / _s, 0, 1)} ms for a second");
	_t = lipsync_make(_b, json_parse(t_read("test/joe.json")).text);
	_a = get_timer();
	lipsync_finish(_t);
	t_log($"speed: with the text in {round((get_timer() - _a) / 1000)} ms");
	_live = lipsync_live(16000);
	_a = get_timer();
	for (i = 0; i < 120; i++) lipsync_live_add(_live, _b, 44 + i * 534, 534);
	t_log($"speed: live, {string_format((get_timer() - _a) / 120000, 0, 3)} ms in each frame at 60 frames a second");
	_a = get_timer();
	for (i = 0; i < 2000; i++) lipsync_weights(_track, i * 0.001);
	t_log($"speed: lipsync_weights {string_format((get_timer() - _a) / 2000, 0, 2)} microseconds");
	_a = get_timer();
	for (i = 0; i < 2000; i++) lipsync_weights(_track, i * 0.001, LIPSYNC_FACE);
	t_log($"speed: lipsync_weights with LIPSYNC_FACE {string_format((get_timer() - _a) / 2000, 0, 2)} microseconds");
	lipsync_shape(_track, 0);
	_a = get_timer();
	for (i = 0; i < 2000; i++) lipsync_shape(_track, i * 0.001);
	t_log($"speed: lipsync_shape {string_format((get_timer() - _a) / 2000, 0, 2)} microseconds");
	buffer_delete(_b);
}

// ------------------------------------------------------------------ the tracks of the demo

function t_make() {
	var _files = ["moss_1", "plum_1", "moss_2", "plum_2", "moss_3", "plum_3", "moss_4", "plum_4", "fish_1", "fish_2", "moon_1", "moon_2", "egg_1", "egg_2", "egg_3", "egg_4", "egg_5", "egg_6", "luna_es", "bones_1", "bones_2"], i, _t, _f, _c, _text, k;
	for (i = 0; i < array_length(_files); i++) {
		_t = lipsync_make_file("voice/" + _files[i] + ".wav", demo_words(_files[i]), i >= 18 ? "es" : "en");
		lipsync_finish(_t);
		_f = file_text_open_write("made/" + _files[i] + ".json");
		file_text_write_string(_f, lipsync_save(_t));
		file_text_close(_f);
		_c = lipsync_cues(_t);
		_text = "";
		for (k = 0; k < array_length(_c); k++) _text += _c[k].name;
		t_log($"{_files[i]}: fits {string_format(lipsync_agreement(_t), 0, 2)}, {__lipsync_spell(demo_words(_files[i]), i >= 18 ? "es" : "en")}, {_text}");
	}
}
