# How the network and the spelling rules were made

You don't need any of this to use GMLipSync. It is here so that you can check it, or train a network for another language.

Python 3 with `numpy scipy onnx onnxruntime torch`. Work in an empty folder that has these files and:

- `voices/`: voices of [Piper](https://huggingface.co/rhasspy/piper-voices), each `<name>.onnx` and `<name>.onnx.json`. Which ones: `LICENSE-THIRD-PARTY.txt`.
- `cmudict.dict` of the [CMU Pronouncing Dictionary](https://github.com/cmusphinx/cmudict).
- Two texts to read out, as `alice.txt` (English) and `quijote.txt` (Spanish), for example from Project Gutenberg.

| | |
|---|---|
| `synth.py` | makes the voices speak, and writes down when each sound begins |
| `feat.py` | what the network sees of 10 ms of sound; the same as in GML |
| `train.py 20 64 net.pt` | trains the network |
| `letters.py` | finds the spelling rules |
| `compare.py net.pt` | the comparison in the main README. `RHUBARB` must be the path of its program |
| `export.py net.pt` | writes `GMLipSync_weights.gml` and the test data |
| `voices.py` | the voices of the demo |
