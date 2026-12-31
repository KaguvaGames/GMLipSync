// GMLipSync: mouths that move with the voice, from any recording or live. Made by Kaguva. See README.md and docs/GUIDE.md.

/// @desc The 15 mouths, one for each kind of sound. The numbers of LIPSYNC_SOUNDS
enum LIPSYNC_MOUTH { SIL, PP, FF, TH, DD, KK, CH, SS, NN, RR, AA, E, IH, OH, OU }

// the sets of shapes
#macro LIPSYNC_SOUNDS 0       // the 15 mouths themselves, with the usual names of visemes
#macro LIPSYNC_CARTOON 1      // the 9 drawings A to H and X that tools for 2D cartoons use
#macro LIPSYNC_CLASSIC 2      // the 10 drawings of the classic animation books: rest, AI, E, O, U, FV, L, MBP, WQ, etc
#macro LIPSYNC_VOWELS 3       // the 5 vowels A I U E O of 3D avatars
#macro LIPSYNC_FACE 4         // 17 face shapes with the names of Apple's ARKit, for 3D faces that have them

#macro LIPSYNC_VERSION "1.0.0"
#macro __LIPSYNC_STEP 0.02    // seconds between two mouths of a track

// ------------------------------------------------------------------ errors

function __lipsync_state() {
	static _s = { error: "" };
	return _s;
}

/// Records why something didn't work, and gives back _value
function __lipsync_fail(_message, _value = undefined) {
	__lipsync_state().error = _message;
	show_debug_message("GMLipSync: " + _message);
	return _value;
}

/// @desc Why the last call didn't work, or "" when nothing went wrong yet. Calling it clears it.
/// @returns {String}
function lipsync_error() {
	var _s = __lipsync_state(), _r = _s.error;
	_s.error = "";
	return _r;
}

function __lipsync_is(_what, _kind) { return is_struct(_what) && variable_struct_exists(_what, "lipsync_kind") && _what.lipsync_kind == _kind; }

/// The track, if it can be used. _ready: must it be finished?
function __lipsync_track(_track, _ready = true) {
	if (!__lipsync_is(_track, "track")) {
		__lipsync_fail("That isn't a track. lipsync_make and lipsync_load give one, or undefined when something was wrong");
		return undefined;
	}
	if (_ready && !_track.ready) {
		__lipsync_fail("The track isn't finished yet: call lipsync_work until it returns true, or lipsync_finish");
		return undefined;
	}
	return _track;
}

// ------------------------------------------------------------------ making tracks

/// @desc Starts a track, the mouths of one recording, from sound in a buffer. The work itself is done by lipsync_work, a little in each step, or by lipsync_finish at once. Don't delete or change the buffer before the track is ready.
/// @param {Id.Buffer} buffer A whole WAV file, or plain samples when you give a rate.
/// @param {String} [text] What is said, if you know it: the mouths get better. Leave it out or give "" when you don't. Write numbers as words.
/// @param {String} [language] The language of the text: "en" English, "es" Spanish, "it" Italian. Others are read letter by letter, which suits most languages but not French or Chinese.
/// @param {Real} [rate] Samples a second, when the buffer has plain samples and not a WAV file.
/// @param {Real} [channels] How many channels plain samples have.
/// @param {String} [format] "s16" (what GameMaker's own recordings and audio buffers have), "u8", "s24", "s32" or "f32".
/// @param {Real} [offset] The byte where plain samples start.
/// @param {Real} [bytes] How many bytes they have. Leave it out for all.
/// @returns {Struct} the track, or undefined
function lipsync_make(_buffer, _text = "", _language = "en", _rate = 0, _channels = 1, _format = "s16", _offset = 0, _bytes = -1) {
	var _w, _size;
	if (!is_real(_buffer) && !is_handle(_buffer)) return __lipsync_fail("lipsync_make needs a buffer");
	if (!buffer_exists(_buffer)) return __lipsync_fail("lipsync_make: there is no such buffer");
	_size = buffer_get_size(_buffer);
	if (!is_numeric(_rate) || _rate == 0) {
		_w = __lipsync_wav(_buffer);
		if (_w == undefined) return __lipsync_fail("The buffer has no WAV file. For plain samples give the rate");
	} else _w = { rate: _rate, channels: _channels, format: _format, offset: _offset, bytes: _bytes };
	if (__lipsync_width(_w.format) == 0) return __lipsync_fail("GMLipSync can't read this kind of sound. It reads WAV files with 8, 16, 24 or 32 bits, not compressed");
	if (!is_numeric(_w.channels) || _w.channels < 1 || _w.channels > 32 || _w.channels != floor(_w.channels)) return __lipsync_fail("The number of channels must be 1 to 32");
	if (!is_numeric(_w.rate) || !(_w.rate >= 4000 && _w.rate <= 400000)) return __lipsync_fail("The rate must be 4000 to 400000 samples a second");
	if (!is_numeric(_w.offset) || !(_w.offset >= 0)) return __lipsync_fail("The offset must be 0 or more");
	_w.offset = floor(_w.offset);
	if (!is_numeric(_w.bytes) || !(_w.bytes >= 0)) _w.bytes = _size;
	_w.bytes = min(_w.bytes, _size - _w.offset);
	var _count = floor(_w.bytes / (__lipsync_width(_w.format) * _w.channels));
	if (_count / _w.rate < 0.03) return __lipsync_fail("There is no sound in the buffer, or less than 0.03 seconds");
	var _frames = floor(_count / _w.rate * 100 + 0.0001);
	return {
		lipsync_kind: "track",
		ready: false,
		seconds: _count / _w.rate,
		count: ceil(_frames / 2),
		shares: [],
		opens: [],
		agreed: 0,
		choices: {},
		job: { buffer: _buffer, wav: _w, at: 0, count: _count, frames: _frames, ear: new __LipsyncEar(_w.rate), raw: [], loud: [], done: 0, text: string(_text), language: string_lower(string(_language)) }
	};
}

/// @desc Starts a track from a WAV file, such as an included file. Like lipsync_make, but it loads the file and takes care of the buffer. In browsers included files can be read this way too.
/// @param {String} file The WAV file.
/// @param {String} [text] What is said, if you know it.
/// @param {String} [language] The language of the text.
/// @returns {Struct} the track, or undefined
function lipsync_make_file(_file, _text = "", _language = "en") {
	if (!is_string(_file) || !file_exists(_file)) return __lipsync_fail("There is no file " + string(_file));
	var _b = buffer_load(_file), _r = lipsync_make(_b, _text, _language);
	if (_r == undefined) buffer_delete(_b);
	else _r.job.own = true;
	return _r;
}

/// @desc Works on a track for some milliseconds. Call it once in each step until it returns true.
/// @param {Struct} track The track.
/// @param {Real} [ms] How long it may work now, about.
/// @returns {Bool} is the track ready?
function lipsync_work(_track, _ms = 4) {
	_track = __lipsync_track(_track, false);
	if (_track == undefined) return false;
	if (_track.ready) return true;
	var _j = _track.job, _until = get_timer() + (is_numeric(_ms) ? max(0, _ms) : 4) * 1000, _n, _w = _j.wav, _e = _j.ear, _bytes = __lipsync_width(_w.format) * _w.channels, _f;
	if (!buffer_exists(_j.buffer) || buffer_get_size(_j.buffer) < _w.offset + _j.count * _bytes) {
		__lipsync_drop(_track);
		return __lipsync_fail("The buffer of the track was deleted before the track was ready", false);
	}
	do {
		if (_j.at < _j.count) {
			_n = min(_j.count - _j.at, ceil(_w.rate / 100));
			__lipsync_feed(_e, _j.buffer, _w.offset + _j.at * _bytes, _n, _w.channels, _w.format);
			_j.at += _n;
		} else _e.flush(min(_j.frames, _e.frames + 1));
		// every second frame gets an answer, as soon as the net can look far enough ahead
		while (_j.done < _track.count) {
			_f = _j.done * 2;
			if (_f + 6 >= _e.frames && _e.frames < _j.frames) break;
			__lipsync_answer(_e, _f, _e.frames - 1, _j.raw, _j.done * 15);
			_j.loud[_j.done] = _e.tops[_f mod __LIPSYNC_KEEP];
			_j.done++;
		}
		if (_j.done >= _track.count) {
			__lipsync_complete(_track);
			return true;
		}
	} until (get_timer() >= _until);
	return false;
}

/// @desc Works on a track until it is ready. The game stands still meanwhile, so do it on a loading screen.
/// @param {Struct} track The track.
/// @returns {Bool} is it ready?
function lipsync_finish(_track) {
	return lipsync_work(_track, 100000000);
}

/// @desc How far the work on a track is, from 0 to 1.
/// @param {Struct} track The track.
/// @returns {Real}
function lipsync_progress(_track) {
	_track = __lipsync_track(_track, false);
	if (_track == undefined) return 0;
	return _track.ready ? 1 : min(0.99, _track.job.done / _track.count);
}

/// The last part of the work: the text, softer changes, and how far the mouth opens
function __lipsync_complete(_track) {
	var _j = _track.job, _n = _track.count, i, _top = -4, _o = [], _spelled, _quiet = 0, k, _near, _raw = variable_clone(_j.raw);
	for (i = 0; i < _n; i++) _top = max(_top, _j.loud[i]);
	for (i = 0; i < _n; i++) {
		_near = _j.loud[i];
		for (k = max(0, i - 5); k <= min(_n - 1, i + 5); k++) _near = max(_near, _j.loud[k]);
		if (_near > _top - 4) __lipsync_loud(_raw, i * 15, _near - _j.loud[i]);
	}
	if (_j.text != "") {
		_spelled = __lipsync_spell(_j.text, _j.language);
		if (_spelled != "") _track.agreed = __lipsync_align(_raw, _n, _spelled);
	}
	for (i = 0; i <= _n; i++) {
		if (i < _n && _j.loud[i] < -13) _quiet++;
		else {
			if (_quiet >= 15 || _quiet == i || i == _n) for (k = i - _quiet; k < i; k++) __lipsync_silent(_raw, k * 15);
			_quiet = 0;
		}
	}
	_track.shares = __lipsync_smooth(_raw, _n);
	for (i = 0; i < _n; i++) _o[i] = clamp(1 + (_j.loud[i] - _top) / 7, 0, 1) * (1 - _track.shares[i * 15]);
	for (i = 0; i < _n; i++) _track.opens[i] = (_o[max(0, i - 1)] + 2 * _o[i] + _o[min(_n - 1, i + 1)]) / 4;
	_track.ready = true;
	__lipsync_drop(_track);
}

/// No sound at all for 0.3 seconds: the mouth rests, whatever the net says. Shorter silences are part of P, B, M, T, K
function __lipsync_silent(_raw, _at) {
	for (var i = 0; i < 15; i++) _raw[@ _at + i] = i == 0 ? 1 : 0;
}

/// The loudest moment of a syllable can't come through closed lips. _below: how far below that moment this one is, as a logarithm
function __lipsync_loud(_raw, _at, _below) {
	if (_below >= 1) return;
	var _v = clamp((_below - 0.4) / 0.6, 0, 1), i, _less;
	_less = _raw[_at + 1] * 0.97 * (1 - _v * _v * (3 - 2 * _v));
	_raw[@ _at + 1] -= _less;
	for (i = 0; i < 15; i++) _raw[@ _at + i] /= 1 - _less;
}

function __lipsync_drop(_track) {
	if (_track.job != undefined && variable_struct_exists(_track.job, "own") && buffer_exists(_track.job.buffer)) buffer_delete(_track.job.buffer);
	_track.job = undefined;
	if (!_track.ready) _track.lipsync_kind = "broken";
}

/// @desc Forgets a track that isn't finished, with the file it had loaded. Finished tracks need no freeing.
/// @param {Struct} track The track.
/// @returns {Undefined}
function lipsync_cancel(_track) {
	if (__lipsync_is(_track, "track") && !_track.ready) __lipsync_drop(_track);
	return undefined;
}

// ------------------------------------------------------------------ keeping tracks

/// @desc A finished track as text, to keep in a file. A track of a minute has about 60 KB. Make the tracks while you develop, and ship the small files with your sounds: then nothing has to be worked out in the game.
/// @param {Struct} track The track.
/// @returns {String} the text, or "" when it didn't work
function lipsync_save(_track) {
	_track = __lipsync_track(_track);
	if (_track == undefined) return "";
	var _n = _track.count, _b = buffer_create(_n * 16, buffer_fixed, 1), i, _r;
	for (i = 0; i < _n * 15; i++) buffer_write(_b, buffer_u8, round(_track.shares[i] * 255));
	for (i = 0; i < _n; i++) buffer_write(_b, buffer_u8, round(_track.opens[i] * 255));
	_r = json_stringify({ lipsync: 1, seconds: _track.seconds, count: _n, agreed: _track.agreed, data: buffer_base64_encode(_b, 0, _n * 16) });
	buffer_delete(_b);
	return _r;
}

/// @desc A track from the text of lipsync_save.
/// @param {String} saved The text.
/// @returns {Struct} the track, or undefined
function lipsync_restore(_saved) {
	var _o = undefined, _b, i, _n, _t, _good = false;
	if (is_string(_saved)) try { _o = json_parse(_saved); } catch (_e) { _o = undefined; }
	if (!is_struct(_o) || !is_numeric(_o[$ "lipsync"]) || !is_numeric(_o[$ "count"]) || !is_numeric(_o[$ "seconds"]) || !is_string(_o[$ "data"])) return __lipsync_fail("That isn't a saved track");
	if (_o.lipsync != 1) return __lipsync_fail("The track was saved by a newer version of GMLipSync");
	_n = _o.count;
	if (!(_n >= 1 && _n <= 10000000 && _n == floor(_n)) || !(_o.seconds > 0) || string_length(_o.data) < _n * 16 * 4 / 3) return __lipsync_fail("The saved track is damaged");
	_b = buffer_base64_decode(_o.data);
	if (_b >= 0 && buffer_exists(_b)) {
		if (buffer_get_size(_b) >= _n * 16) {
			_good = true;
			_t = { lipsync_kind: "track", ready: true, seconds: _o.seconds, count: _n, shares: array_create(_n * 15, 0), opens: array_create(_n, 0), agreed: is_numeric(_o[$ "agreed"]) ? _o.agreed : 0, choices: {}, job: undefined };
			for (i = 0; i < _n * 15; i++) _t.shares[i] = buffer_peek(_b, i, buffer_u8) / 255;
			for (i = 0; i < _n; i++) _t.opens[i] = buffer_peek(_b, _n * 15 + i, buffer_u8) / 255;
		}
		buffer_delete(_b);
	}
	return _good ? _t : __lipsync_fail("The saved track is damaged");
}

/// @desc A track from a file with the text of lipsync_save.
/// @param {String} file The file.
/// @returns {Struct} the track, or undefined
function lipsync_load(_file) {
	if (!is_string(_file) || !file_exists(_file)) return __lipsync_fail("There is no file " + string(_file));
	var _b = buffer_load(_file), _t = buffer_get_size(_b) > 0 ? buffer_read(_b, buffer_text) : "";
	buffer_delete(_b);
	return lipsync_restore(_t);
}

// ------------------------------------------------------------------ reading tracks

/// @desc How much of each shape the mouth has at a moment of the recording: a list of numbers from 0 to 1. Ask with the place of the sound that plays, audio_sound_get_track_position.
/// @param {Struct} track The track.
/// @param {Real} seconds The moment. Before the start and after the end the mouth rests.
/// @param {Real} [set] The set of shapes, such as LIPSYNC_CARTOON.
/// @returns {Array<Real>} one number for each shape, in the order of lipsync_names. [] when it didn't work
function lipsync_weights(_track, _seconds, _set = LIPSYNC_SOUNDS) {
	_track = __lipsync_track(_track);
	var _def = __lipsync_set(_set), i, _r, _t, _a, _b, _f;
	if (_track == undefined) return [];
	if (_def == undefined) return __lipsync_fail("There is no set of shapes " + string(_set), []);
	_r = array_create(15, 0);
	_t = __lipsync_place(_track, _seconds);
	if (_t < 0) _r[0] = 1;
	else {
		_a = floor(_t);
		_f = _t - _a;
		_b = min(_track.count - 1, _a + 1) * 15;
		_a *= 15;
		for (i = 0; i < 15; i++) _r[i] = lerp(_track.shares[_a + i], _track.shares[_b + i], _f);
	}
	return _set == LIPSYNC_SOUNDS ? _r : __lipsync_to_set(_def, _r, 0);
}

/// The step of a moment with its fraction, -1 outside of the recording
function __lipsync_place(_track, _seconds) {
	if (!is_numeric(_seconds) || !(_seconds >= 0 && _seconds <= _track.seconds)) return -1;
	return clamp(_seconds / __LIPSYNC_STEP - 0.25, 0, _track.count - 1);
}

/// @desc How far the mouth opens at a moment, from 0 to 1, from the loudness of the voice alone. For a puppet with one flap, or to open a mouth wider when somebody shouts.
/// @param {Struct} track The track.
/// @param {Real} seconds The moment.
/// @returns {Real}
function lipsync_opening(_track, _seconds) {
	_track = __lipsync_track(_track);
	if (_track == undefined) return 0;
	var _t = __lipsync_place(_track, _seconds), _a;
	if (_t < 0) return 0;
	_a = floor(_t);
	return lerp(_track.opens[_a], _track.opens[min(_track.count - 1, _a + 1)], _t - _a);
}

/// The choices of a track for a set, worked out once
function __lipsync_choices(_track, _set) {
	var _key = "s" + string(_set), _def = __lipsync_set(_set);
	if (_def == undefined) return __lipsync_fail("There is no set of shapes " + string(_set));
	if (_track.choices[$ _key] == undefined) _track.choices[$ _key] = __lipsync_choose(_def, _track.shares, _track.count);
	return _track.choices[$ _key];
}

/// @desc The one shape to show at a moment: the frame of a sprite. It is chosen with the whole recording in view, so that no picture is gone before the eye sees it.
/// @param {Struct} track The track.
/// @param {Real} seconds The moment.
/// @param {Real} [set] The set of shapes. LIPSYNC_VOWELS and LIPSYNC_FACE are made to be mixed: take lipsync_weights for them.
/// @returns {Real} the number of the shape, in the order of lipsync_names. -1 when it didn't work
function lipsync_shape(_track, _seconds, _set = LIPSYNC_CARTOON) {
	_track = __lipsync_track(_track);
	if (_track == undefined) return -1;
	var _c = __lipsync_choices(_track, _set), _t, _low = 0, _high, _mid;
	if (_c == undefined) return -1;
	_t = (is_numeric(_seconds) && _seconds >= 0 && _seconds <= _track.seconds) ? floor(_seconds / __LIPSYNC_STEP) : -1;
	if (_t < 0) return __lipsync_rest(_set);
	_high = array_length(_c) / 2 - 1;
	while (_low < _high) {
		_mid = ceil((_low + _high) / 2);
		if (_c[_mid * 2] <= _t) _low = _mid;
		else _high = _mid - 1;
	}
	return _c[_low * 2 + 1];
}

/// The shape of a mouth at rest
function __lipsync_rest(_set) { return _set == LIPSYNC_CARTOON ? 8 : 0; }

/// @desc All shapes of a recording one after another, for timelines, for export, or to look at.
/// @param {Struct} track The track.
/// @param {Real} [set] The set of shapes.
/// @returns {Array<Struct>} a list of { time, length, shape, name }, in seconds
function lipsync_cues(_track, _set = LIPSYNC_CARTOON) {
	_track = __lipsync_track(_track);
	if (_track == undefined) return [];
	var _c = __lipsync_choices(_track, _set), i, _r = [], _n, _to, _names;
	if (_c == undefined) return [];
	_names = __lipsync_set(_set).names;
	_n = array_length(_c);
	for (i = 0; i < _n; i += 2) {
		_to = i + 2 < _n ? _c[i + 2] * __LIPSYNC_STEP : _track.seconds;
		array_push(_r, { time: _c[i] * __LIPSYNC_STEP, length: _to - _c[i] * __LIPSYNC_STEP, shape: _c[i + 1], name: _names[_c[i + 1]] });
	}
	return _r;
}

/// @desc How long the recording of a track is, in seconds.
/// @param {Struct} track The track.
/// @returns {Real}
function lipsync_length(_track) {
	_track = __lipsync_track(_track, false);
	return _track == undefined ? 0 : _track.seconds;
}

/// @desc How well the text you gave fits the recording, from 0 to 1. Below about 0.2 it is probably the text of another recording. 0 without a text.
/// @param {Struct} track The track.
/// @returns {Real}
function lipsync_agreement(_track) {
	_track = __lipsync_track(_track);
	return _track == undefined ? 0 : _track.agreed;
}

// ------------------------------------------------------------------ live

/// @desc Listens to sound as it comes: a microphone, a voice chat, speech that is being made. The mouth is about 0.07 seconds behind the sound.
/// @param {Real} [rate] Samples a second of the sound.
/// @param {Real} [channels] How many channels it has.
/// @param {String} [format] "s16", "u8", "s24", "s32" or "f32".
/// @returns {Struct} the listener, or undefined
function lipsync_live(_rate = 16000, _channels = 1, _format = "s16") {
	if (!is_numeric(_rate) || !(_rate >= 4000 && _rate <= 400000)) return __lipsync_fail("The rate must be 4000 to 400000 samples a second");
	if (!is_numeric(_channels) || _channels < 1 || _channels > 32 || _channels != floor(_channels)) return __lipsync_fail("The number of channels must be 1 to 32");
	if (__lipsync_width(_format) == 0) return __lipsync_fail("The format must be \"s16\", \"u8\", \"s24\", \"s32\" or \"f32\"");
	var _r = { lipsync_kind: "live", rate: _rate, channels: _channels, format: _format, ear: undefined, done: 0, raw: [], soft: [], open: 0 };
	__lipsync_clear(_r);
	return _r;
}

function __lipsync_clear(_live) {
	_live.ear = new __LipsyncEar(_live.rate);
	_live.done = 0;
	_live.raw = array_create(15, 0);
	_live.soft = array_create(15, 0);
	_live.soft[0] = 1;
	_live.open = 0;
	_live.quiet = 15;
}

/// @desc Gives a listener the next piece of sound. Any length is fine. It works on about 5 ms of each frame on a PC without YYC, much less with it: the README has the numbers.
/// @param {Struct} live The listener.
/// @param {Id.Buffer} buffer The buffer with the samples.
/// @param {Real} [offset] The byte where they start.
/// @param {Real} [bytes] How many bytes. Leave it out for all from there on.
/// @returns {Bool} did it work?
function lipsync_live_add(_live, _buffer, _offset = 0, _bytes = -1) {
	if (!__lipsync_is(_live, "live")) return __lipsync_fail("That isn't a listener: lipsync_live gives one", false);
	if ((!is_real(_buffer) && !is_handle(_buffer)) || !buffer_exists(_buffer)) return __lipsync_fail("lipsync_live_add: there is no such buffer", false);
	if (!is_numeric(_offset) || !(_offset >= 0)) return __lipsync_fail("The offset must be 0 or more", false);
	var _size = buffer_get_size(_buffer) - floor(_offset), _w = __lipsync_width(_live.format) * _live.channels, _n, _at = floor(_offset), _e = _live.ear, _part, i, _v, _fast, _f, _sum, _total, _near, _more = __lipsync_more();
	if (is_numeric(_bytes) && _bytes >= 0) _size = min(_size, _bytes);
	_n = floor(_size / _w);
	while (_n > 0) {
		_part = min(_n, ceil(_live.rate / 100));
		__lipsync_feed(_e, _buffer, _at, _part, _live.channels, _live.format);
		_at += _part * _w;
		_n -= _part;
		while (_live.done * 2 + 6 < _e.frames) {
			_f = _live.done * 2;
			__lipsync_answer(_e, _f, _e.frames - 1, _live.raw, 0);
			_near = -99;
			for (i = max(0, _f - 10); i < min(_e.frames, _f + 7); i++) _near = max(_near, _e.tops[i mod __LIPSYNC_KEEP]);
			if (_near > _e.loudest - 4) __lipsync_loud(_live.raw, 0, _near - _e.tops[_f mod __LIPSYNC_KEEP]);
			_live.quiet = _e.tops[_f mod __LIPSYNC_KEEP] < -13 ? _live.quiet + 1 : 0;
			if (_live.quiet >= 15) __lipsync_silent(_live.raw, 0);
			_sum = 0;
			_total = 0;
			for (i = 0; i < 15; i++) _sum += _live.raw[i] * _more[i];
			for (i = 0; i < 15; i++) {
				_v = _live.raw[i] * _more[i] / _sum;
				_fast = (i == 1 || i == 2) && _v > _live.soft[i] ? 0.85 : 0.45;
				_live.soft[i] = lerp(_live.soft[i], _v, _fast);
				_total += _live.soft[i];
			}
			for (i = 0; i < 15; i++) _live.soft[i] /= _total;      // the lips are faster than the rest
			_live.open = lerp(_live.open, __lipsync_open(_e.tops[_f mod __LIPSYNC_KEEP], _e.loudest) * (1 - _live.raw[0]), 0.5);
			_live.done++;
		}
	}
	return true;
}

/// @desc The mouth of a listener now: how much of each shape, from 0 to 1.
/// @param {Struct} live The listener.
/// @param {Real} [set] The set of shapes.
/// @returns {Array<Real>} one number for each shape. [] when it didn't work
function lipsync_live_weights(_live, _set = LIPSYNC_SOUNDS) {
	if (!__lipsync_is(_live, "live")) return __lipsync_fail("That isn't a listener: lipsync_live gives one", []);
	return lipsync_convert(_live.soft, _set);
}

/// @desc How far the mouth of a listener opens now, from 0 to 1, from the loudness alone.
/// @param {Struct} live The listener.
/// @returns {Real}
function lipsync_live_opening(_live) {
	if (!__lipsync_is(_live, "live")) return __lipsync_fail("That isn't a listener: lipsync_live gives one", 0);
	return _live.open;
}

/// @desc Lets a listener start again: the mouth rests and the loudness is learned anew. For another person, or after a break.
/// @param {Struct} live The listener.
/// @returns {Bool} did it work?
function lipsync_live_clear(_live) {
	if (!__lipsync_is(_live, "live")) return __lipsync_fail("That isn't a listener: lipsync_live gives one", false);
	__lipsync_clear(_live);
	return true;
}

// ------------------------------------------------------------------ shapes

/// @desc The names of the shapes of a set, in their order.
/// @param {Real} [set] The set.
/// @returns {Array<String>}
function lipsync_names(_set = LIPSYNC_CARTOON) {
	var _def = __lipsync_set(_set);
	if (_def == undefined) return __lipsync_fail("There is no set of shapes " + string(_set), []);
	return variable_clone(_def.names);
}

/// @desc Turns the 15 numbers of LIPSYNC_SOUNDS into the shapes of another set.
/// @param {Array<Real>} weights 15 numbers.
/// @param {Real} set The set.
/// @returns {Array<Real>} [] when it didn't work
function lipsync_convert(_weights, _set) {
	var _def = __lipsync_set(_set), i;
	if (_def == undefined) return __lipsync_fail("There is no set of shapes " + string(_set), []);
	if (!is_array(_weights) || array_length(_weights) < 15) return __lipsync_fail("lipsync_convert needs the 15 numbers of LIPSYNC_SOUNDS", []);
	for (i = 0; i < 15; i++) if (!is_numeric(_weights[i])) return __lipsync_fail("lipsync_convert needs numbers", []);
	return __lipsync_to_set(_def, _weights, 0);
}

/// @desc The shape that has the most of a list of numbers.
/// @param {Array<Real>} weights The numbers, from lipsync_weights, lipsync_live_weights or lipsync_convert.
/// @returns {Real} its place in the list, -1 for an empty list
function lipsync_strongest(_weights) {
	if (!is_array(_weights)) return -1;
	var _r = -1, i;
	for (i = 0; i < array_length(_weights); i++) if (is_numeric(_weights[i]) && (_r < 0 || _weights[i] > _weights[_r])) _r = i;
	return _r;
}

/// @desc The mouths that a text makes, read by its letters: how GMLipSync understands the text you give with a recording.
/// @param {String} text The text.
/// @param {String} [language] Its language, as in lipsync_make.
/// @returns {Array<Real>} numbers of LIPSYNC_SOUNDS. 0 is a rest between two sentences
function lipsync_spell(_text, _language = "en") {
	var _t = __lipsync_spell(string(_text), string_lower(string(_language))), i, _c, _r = [];
	for (i = 1; i <= string_length(_t); i++) {
		_c = string_char_at(_t, i);
		if (_c != " ") array_push(_r, string_pos(_c, __LIPSYNC_LETTERS) - 1);
	}
	return _r;
}
