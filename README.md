# GMLipSync

Mouths that move with the voice, for GameMaker. Give it a recording, or sound as it comes in, and it says how the mouth stands at each moment: for sprites, 2D skeletons and 3D faces. Every function starts with `lipsync_`.

![The demo: two puppets of a night radio show](docs/demo.jpg)

[Watch the film, with sound](docs/gmlipsync.mp4): both voices are made by a computer, and every mouth in it comes from GMLipSync while it plays.

- **It listens.** A very small neural network, trained for this, hears which of 15 mouth shapes a sound needs. Nobody has to draw a time line.
- **Not tied to a language.** It hears sounds, not words. It learned from English and Spanish.
- **Better with the text.** If you have it, give it too: in English and Spanish it then knows which sounds must come, above all when the lips have to meet.
- **From a file or live:** from a microphone, a voice chat or a computer voice, bit by bit.
- **The usual sets of shapes:** 15 sounds (as on VR headsets), 9 drawings (as animators use), 10 drawings (Preston Blair), 5 vowels (as in VRM and Live2D figures), 17 shapes of 3D faces (with the names that iPhones use), and one number for "how open".
- **All GML, in 7 scripts.** No extension, no server, no model file to download. The same numbers on every platform.
- **Doesn't stop your game:** it works for as many milliseconds in a step as you allow.

```gml
// Create
track = lipsync_make_file("hello.wav", "Hello, my friend!");
voice = -1;

// Step: 4 ms of work in each step, then play
if (voice < 0 && lipsync_work(track)) voice = audio_play_sound(snd_hello, 1, false);

// Draw: the mouth of this moment
draw_sprite(spr_mouth, lipsync_shape(track, audio_sound_get_track_position(voice)), x, y);
```

**Start here:** [the guide](docs/GUIDE.md). All functions: [docs/API.md](docs/API.md).

## When to use it

| | Without | With GMLipSync |
|---|---|---|
| A mouth that opens and closes at random | easy, but "m" with an open mouth looks wrong at once | the lips meet for P, B and M |
| A mouth that follows the loudness | plain GML can do it (also here: `lipsync_opening`) | right for "a" against "i", for round lips and for teeth |
| Mouths drawn into a time line by hand | the best result, and hours for each minute | seconds for each minute |
| Many lines, many languages | a tool to run again after each new recording | the game listens itself |

**Better with something else:** a crowd in the distance needs only the loudness. For the close-up that everybody will remember, let an animator go over the result: `lipsync_save` gives a text that is easy to change.

## How good is it?

Measured with three computer voices that the training never heard: the program that speaks also tells when each sound begins, so the right answer is known exactly. The same sound files went through [Rhubarb Lip Sync](https://github.com/DanielSWolf/rhubarb-lip-sync) 1.14, a well-known free program for computers. **Not measured: recordings of real people.** GMLipSync learned from computer voices only, so expect real voices, and above all noisy ones, to come out somewhat worse.

| Voice | | right mouth of 9 | lips meet for P, B, M | meet when they shouldn't |
|---|---|---|---|---|
| "Joe", American | GMLipSync | **60.2%** | **94** of 113 | 0.40 a second |
| | Rhubarb | 55.3% | 81 of 113 | 0.05 a second |
| | Rhubarb with the text | 56.6% | 87 of 113 | **0.01** a second |
| "VCTK", many British speakers | GMLipSync | **59.7%** | **66** of 94 | 0.22 a second |
| | Rhubarb | 51.9% | 61 of 94 | **0.11** a second |
| "Carl", Spanish | GMLipSync | **46.6%** | **81** of 127 | **0.53** a second |
| | Rhubarb | 37.3% | 80 of 127 | 0.62 a second |

- **Of all 15 sounds it picks the right one about half the time in English, and less in Spanish:** 45.6% ("Joe"), 50.5% ("VCTK") and 27.8% ("Carl") of the moments, without the text. With the text, "Joe" rises to 52.9%; with a wrong text it falls to 36.4%. The table above has higher numbers because several sounds share one of the 9 drawings.
- These numbers look low because sounds flow into each other: a mouth that comes 50 ms early counts as wrong and looks right.
- GMLipSync closes the lips too often. We chose that: a missing "m" is seen at once, a short extra one hardly. Give it the text when you have it.
- Rhubarb follows its own drawing rules, which are not wrong because they differ from ours. The table shows how near both come to the sounds.

You can repeat it with [tools/train/compare.py](tools/train/README.md).

## The demo

Open `source/GMLipSync_gml/GMLipSync.yyp` and run it. The menu has the showcase (*Radio Moon*) and one small page for each part: drawings, all the sets, making a track, live sound, a crowd. Mouse, finger, or arrows and Space. It fits a phone held upright too.

*More characters* has four that use the same numbers in other ways: a goldfish and the moon (3D faces), six eggs that talk in turn, and a skeleton of paper whose 2D bones hang on one another (keys 1 to 4). How a mouth becomes a face is in `demo_face` and `scripts/scr_demo_cast`.

All voices in the demo are made by a computer. The new lines of these four were said by the Piper voices kristin and joe (public domain and CC0) and davefx (CC0, Spanish), then made higher or lower. Nothing records you: the page *Live* plays a file in small pieces, as a microphone would send them.

## Tested

The same three recordings go through a Python version of the network and through GML, and must give the same mouths. Then come sound formats (8, 16 and 32 bit, mono and stereo, 8 to 48 kHz), live sound in pieces of every size against the whole file, saving, all the sets, wrong calls and damaged files.

| Platform | Passed | Failed |
|---|---|---|
| Windows, 2027-01-02 | 209 | 0 |
| macOS (Apple M1), 2027-01-01 | 209 | 0 |
| Linux (Ubuntu, in a virtual machine), 2027-01-01 | 209 | 0 |
| HTML5 (Edge, no window), 2027-01-02 | 209 | 0 |
| Android 15 (emulator, 64-bit ARM) | 204 | 0 |
| iOS (simulator) | 204 | 0 |
| A real iPhone 13 | 204 | 0 |
| A real Pixel 9 | 204 | 0 |

On 2027-01-01 five checks were added, that each shader of the demo compiled: 209 where the test was run after that.

## Never tried

- A real microphone, and the demo by hand on a real phone: on the iPhone 13 and the Pixel 9 only the self-test ran, once on each.
- Recordings of real people were not measured; see above.
- Singing, shouting, whispering, voices with music behind them. Expect worse mouths.
- Languages other than English and Spanish. The network learned from these two.
- Consoles, Opera GX, Firefox, Safari.

## Speed

Measured with other programs running, so only a rough idea. GameMaker's compiler (YYC) should be faster; that wasn't measured.

| | Windows PC | Mac mini M1 | Edge on the same PC | iPhone 13 | Pixel 9 |
|---|---|---|---|---|---|
| Make a track, for each second of voice | 306 ms | 188 ms | 107 ms | 161 ms | 156 ms |
| The same as part of a 60 fps frame, live | 4.9 ms | 2.7 ms | 1.7 ms | 2.5 ms | 2.6 ms |
| Read the drawing of a moment | 0.008 ms | 0.004 ms | 0.003 ms | 0.004 ms | 0.005 ms |
| Read the weights of all 15 sounds | 0.014 ms | 0.007 ms | 0.006 ms | 0.006 ms | 0.007 ms |

Live sound for one voice takes up to a third of a frame, so don't let ten people talk live at once. Make tracks while you build the game, and nothing is left to do in it.

## What else there is

Checked in December 2026.

- YoYo Games has nothing for lip sync among its public repositories.
- [Rhubarb Lip Sync](https://github.com/DanielSWolf/rhubarb-lip-sync) (MIT) makes a time line on your computer before you build the game. It can't run in the game. If you know it and like its drawings, keep it.

## Support

GMLipSync is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva
on Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.

## Licence

Free for any purpose, also in games you sell, with one line in the credits:

> Uses GMLipSync by Kaguva

See [LICENSE](LICENSE). The network learned from free computer voices, and the spelling rules from a free dictionary. Give their notices with your game as well: [LICENSE-THIRD-PARTY.txt](LICENSE-THIRD-PARTY.txt).
