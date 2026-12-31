# Every function

Written from the comments in the source by `tools/gen_api.py`. `name = value` is what you get when you leave that argument out.
The [guide](GUIDE.md) shows how they work together.

A wrong call never stops the game: the function returns `false`, `undefined`, `""` or `[]`, and `lipsync_error` says why.

## Errors

### `lipsync_error()`

Why the last call didn't work, or "" when nothing went wrong yet. Calling it clears it.

Returns `String`

## Making tracks

### `lipsync_make(buffer, text = "", language = "en", rate = 0, channels = 1, format = "s16", offset = 0, bytes = -1)`

Starts a track, the mouths of one recording, from sound in a buffer. The work itself is done by lipsync_work, a little in each step, or by lipsync_finish at once. Don't delete or change the buffer before the track is ready.

- `buffer`: A whole WAV file, or plain samples when you give a rate.
- `text`: What is said, if you know it: the mouths get better. Leave it out or give "" when you don't. Write numbers as words.
- `language`: The language of the text: "en" English, "es" Spanish, "it" Italian. Others are read letter by letter, which suits most languages but not French or Chinese.
- `rate`: Samples a second, when the buffer has plain samples and not a WAV file.
- `channels`: How many channels plain samples have.
- `format`: "s16" (what GameMaker's own recordings and audio buffers have), "u8", "s24", "s32" or "f32".
- `offset`: The byte where plain samples start.
- `bytes`: How many bytes they have. Leave it out for all.

Returns `Struct`: the track, or undefined

### `lipsync_make_file(file, text = "", language = "en")`

Starts a track from a WAV file, such as an included file. Like lipsync_make, but it loads the file and takes care of the buffer. In browsers included files can be read this way too.

- `file`: The WAV file.
- `text`: What is said, if you know it.
- `language`: The language of the text.

Returns `Struct`: the track, or undefined

### `lipsync_work(track, ms = 4)`

Works on a track for some milliseconds. Call it once in each step until it returns true.

- `track`: The track.
- `ms`: How long it may work now, about.

Returns `Bool`: is the track ready?

### `lipsync_finish(track)`

Works on a track until it is ready. The game stands still meanwhile, so do it on a loading screen.

- `track`: The track.

Returns `Bool`: is it ready?

### `lipsync_progress(track)`

How far the work on a track is, from 0 to 1.

- `track`: The track.

Returns `Real`

### `lipsync_cancel(track)`

Forgets a track that isn't finished, with the file it had loaded. Finished tracks need no freeing.

- `track`: The track.

Returns `Undefined`

## Keeping tracks

### `lipsync_save(track)`

A finished track as text, to keep in a file. A track of a minute has about 60 KB. Make the tracks while you develop, and ship the small files with your sounds: then nothing has to be worked out in the game.

- `track`: The track.

Returns `String`: the text, or "" when it didn't work

### `lipsync_restore(saved)`

A track from the text of lipsync_save.

- `saved`: The text.

Returns `Struct`: the track, or undefined

### `lipsync_load(file)`

A track from a file with the text of lipsync_save.

- `file`: The file.

Returns `Struct`: the track, or undefined

## Reading tracks

### `lipsync_weights(track, seconds, set = LIPSYNC_SOUNDS)`

How much of each shape the mouth has at a moment of the recording: a list of numbers from 0 to 1. Ask with the place of the sound that plays, audio_sound_get_track_position.

- `track`: The track.
- `seconds`: The moment. Before the start and after the end the mouth rests.
- `set`: The set of shapes, such as LIPSYNC_CARTOON.

Returns `Array<Real>`: one number for each shape, in the order of lipsync_names. [] when it didn't work

### `lipsync_opening(track, seconds)`

How far the mouth opens at a moment, from 0 to 1, from the loudness of the voice alone. For a puppet with one flap, or to open a mouth wider when somebody shouts.

- `track`: The track.
- `seconds`: The moment.

Returns `Real`

### `lipsync_shape(track, seconds, set = LIPSYNC_CARTOON)`

The one shape to show at a moment: the frame of a sprite. It is chosen with the whole recording in view, so that no picture is gone before the eye sees it.

- `track`: The track.
- `seconds`: The moment.
- `set`: The set of shapes. LIPSYNC_VOWELS and LIPSYNC_FACE are made to be mixed: take lipsync_weights for them.

Returns `Real`: the number of the shape, in the order of lipsync_names. -1 when it didn't work

### `lipsync_cues(track, set = LIPSYNC_CARTOON)`

All shapes of a recording one after another, for timelines, for export, or to look at.

- `track`: The track.
- `set`: The set of shapes.

Returns `Array<Struct>`: a list of { time, length, shape, name }, in seconds

### `lipsync_length(track)`

How long the recording of a track is, in seconds.

- `track`: The track.

Returns `Real`

### `lipsync_agreement(track)`

How well the text you gave fits the recording, from 0 to 1. Below about 0.2 it is probably the text of another recording. 0 without a text.

- `track`: The track.

Returns `Real`

## Live

### `lipsync_live(rate = 16000, channels = 1, format = "s16")`

Listens to sound as it comes: a microphone, a voice chat, speech that is being made. The mouth is about 0.07 seconds behind the sound.

- `rate`: Samples a second of the sound.
- `channels`: How many channels it has.
- `format`: "s16", "u8", "s24", "s32" or "f32".

Returns `Struct`: the listener, or undefined

### `lipsync_live_add(live, buffer, offset = 0, bytes = -1)`

Gives a listener the next piece of sound. Any length is fine. Costs about as much time as the sound is long, times a few hundredths: see the README.

- `live`: The listener.
- `buffer`: The buffer with the samples.
- `offset`: The byte where they start.
- `bytes`: How many bytes. Leave it out for all from there on.

Returns `Bool`: did it work?

### `lipsync_live_weights(live, set = LIPSYNC_SOUNDS)`

The mouth of a listener now: how much of each shape, from 0 to 1.

- `live`: The listener.
- `set`: The set of shapes.

Returns `Array<Real>`: one number for each shape. [] when it didn't work

### `lipsync_live_opening(live)`

How far the mouth of a listener opens now, from 0 to 1, from the loudness alone.

- `live`: The listener.

Returns `Real`

### `lipsync_live_clear(live)`

Lets a listener start again: the mouth rests and the loudness is learned anew. For another person, or after a break.

- `live`: The listener.

Returns `Bool`: did it work?

## Shapes

### `lipsync_names(set = LIPSYNC_CARTOON)`

The names of the shapes of a set, in their order.

- `set`: The set.

Returns `Array<String>`

### `lipsync_convert(weights, set)`

Turns the 15 numbers of LIPSYNC_SOUNDS into the shapes of another set.

- `weights`: 15 numbers.
- `set`: The set.

Returns `Array<Real>`: [] when it didn't work

### `lipsync_strongest(weights)`

The shape that has the most of a list of numbers.

- `weights`: The numbers, from lipsync_weights, lipsync_live_weights or lipsync_convert.

Returns `Real`: its place in the list, -1 for an empty list

### `lipsync_spell(text, language = "en")`

The mouths that a text makes, read by its letters: how GMLipSync understands the text you give with a recording.

- `text`: The text.
- `language`: Its language, as in lipsync_make.

Returns `Array<Real>`: numbers of LIPSYNC_SOUNDS. 0 is a rest between two sentences
