# The guide

GMLipSync listens to a voice and says how the mouth stands at each moment. You draw the mouth.

- [Install](#install)
- [The first talking face](#the-first-talking-face)
- [Tracks](#tracks): recordings that you have before they play
- [Give it the text](#give-it-the-text)
- [Live](#live): microphone, voice chat, streams
- [The sets of shapes](#the-sets-of-shapes)
- [Drawing the mouth](#drawing-the-mouth): sprites, 2D skeletons, 3D faces
- [Many people](#many-people)
- [What it can't do](#what-it-cant-do)

## Install

Copy the scripts of the folder `GMLipSync` (7 scripts) into your project, for example with *Tools > Create Local Package*
in the demo project and *Import Local Package* in yours. There is no extension, and nothing to set up.

## The first talking face

You need a voice as a WAV file among the included files, and a sprite with 9 pictures of a mouth: A, B, C, D, E, F, G, H
and X. [The table below](#lipsync_cartoon) says what each one looks like.

```gml
// Create
track = lipsync_make_file("hello.wav");
voice = -1;

// Step: work on it for 4 ms in each step, then play
if (voice < 0 && lipsync_work(track)) voice = audio_play_sound(snd_hello, 1, false);

// Draw
var _t = voice >= 0 && audio_is_playing(voice) ? audio_sound_get_track_position(voice) : -1;
draw_sprite(spr_mouth, lipsync_shape(track, _t), x, y);
```

Take the time from the sound, not from a clock of your own: then the mouth can never run away from the voice.
Before the start and after the end every mouth rests, so -1 is a good time for "nothing plays".

## Tracks

A track is all the mouths of one recording. It can be made while the game runs, or once while you make the game:

```gml
// once, on your computer
var _t = lipsync_make_file("hello.wav", "Hello, my friend!");
lipsync_finish(_t);                                  // the game stands still until it is ready
var _f = file_text_open_write("hello.json");
file_text_write_string(_f, lipsync_save(_t));
file_text_close(_f);

// in the game: nothing to work out
track = lipsync_load("hello.json");
```

A saved track has about 700 letters for each second of the voice. With saved tracks you can ship the voices as normal
sounds (OGG); only `lipsync_make` needs a WAV file or plain samples.

Sound that isn't in a file: give the buffer, and how its samples look.

```gml
track = lipsync_make(buffer, "", "", 22050, 1, "s16");
```

If something is wrong you get `undefined`, and `lipsync_error()` says why.

## Give it the text

When you know what is said, say so. The mouths get clearly better, above all the closed lips of P, B and M:

```gml
track = lipsync_make_file("hello.wav", "Hello, my friend!", "en");
```

- The languages are `"en"`, `"es"` and `"it"`. The text of any other language is read letter by letter. That suits most
  languages with Latin, Cyrillic, Greek or Japanese kana letters. It doesn't suit French, and Chinese characters are left out.
- Write numbers as words, and leave out what nobody says, such as *(laughs)*.
- `lipsync_agreement(track)` says from 0 to 1 how well the text fits. A low number often means the wrong text for this file.
- Without a text any language works.

## Live

For sound that comes bit by bit. This is a microphone, with GameMaker's own functions:

```gml
// Create
live = lipsync_live(16000);
recording = audio_start_recording(0);

// Asynchronous > Audio Recording
if (async_load[? "channel_index"] == 0) lipsync_live_add(live, async_load[? "buffer_id"], 0, async_load[? "data_len"]);

// Draw
var _w = lipsync_live_weights(live, LIPSYNC_CARTOON);
draw_sprite(spr_mouth, lipsync_strongest(_w), x, y);
```

Give each person of a voice chat their own `lipsync_live`. The mouth is about 0.07 seconds behind the sound you give,
because it has to hear a little of what comes next. If you play the voice yourself, play it that much later and both are together.

## The sets of shapes

Everything is worked out as 15 mouths, and turned into the set you ask for. `lipsync_names(set)` gives the names,
`lipsync_weights` the share of each one from 0 to 1.

### LIPSYNC_SOUNDS

The 15 mouths themselves, with the names that VR and avatar tools use:
`sil PP FF TH DD kk CH SS nn RR aa E ih oh ou`. The enum `LIPSYNC_MOUTH` has their numbers.

### LIPSYNC_CARTOON

The 9 drawings of tools for 2D cartoons.

| | Name | The mouth | Heard in |
|---|---|---|---|
| 0 | A | lips closed and pressed | **p**, **b**, **m** |
| 1 | B | a little open, teeth together | most consonants, s**ee** |
| 2 | C | open | b**e**d |
| 3 | D | wide open | c**a**r |
| 4 | E | open and a little round | b**o**at, b**ir**d |
| 5 | F | small and round | m**oo**n, **w** |
| 6 | G | upper teeth on the lower lip | **f**, **v** |
| 7 | H | open, tongue up behind the teeth | **l** |
| 8 | X | closed, at rest | silence |

### LIPSYNC_CLASSIC

The 10 drawings of the classic animation books: `rest AI E O U FV L MBP WQ etc`, numbered from 0 in this order.

### LIPSYNC_VOWELS

`A I U E O`: the five vowels that most anime-style 3D avatars have as blend shapes. The closed mouth is all five at 0.

### LIPSYNC_FACE

17 blend shapes with the names that Apple's ARKit gives them (`jawOpen`, `mouthClose`, `mouthFunnel`, `mouthPucker`...).
Many 3D faces have them. They don't add up to 1.

## Drawing the mouth

**Sprites.** `lipsync_shape(track, time)` gives one picture. It is chosen over the whole recording, so that no picture is
too short to see. `lipsync_cues(track)` is the same as a list, `[{ time, length, shape, name }, ...]`, for example to put it
into a sequence.

**A mouth of points or bones.** `lipsync_weights(track, time)` gives soft numbers. Give each mouth a position of your
bones and mix them:

```gml
var _w = lipsync_weights(track, _t), _open = 0;
for (var i = 0; i < 15; i++) _open += _w[i] * jaw[i];         // jaw: how far each of the 15 mouths opens
_open *= 0.6 + 0.6 * lipsync_opening(track, _t);              // loud words open wider
```

The function `demo_face` in the demo does just this for a jaw, wide and round lips, teeth and a tongue. Copy it.

**3D faces.** `lipsync_weights(track, time, LIPSYNC_FACE)` or `LIPSYNC_VOWELS`, straight into the weights of the blend
shapes. `lipsync_names` gives the names to look them up in the model once.

## Many people

For people far away, `lipsync_opening(track, time)` alone is enough: one number, from 0 to 1. It costs nearly nothing.

## What it can't do

- It hears the mouth, not the words. It isn't speech recognition.
- Music and noise behind a voice disturb it. Give it the voice alone, and play the mix.
- It isn't always right. [The README](../README.md) says how often, measured. The eye forgives most of it; the closed lips of P, B and M
  are what people see, so give the text when you have it.
- It gives the mouth, not the brows, the eyes or the feeling.
