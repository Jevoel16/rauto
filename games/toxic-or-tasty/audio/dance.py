"""Makes the tune of the music box: my own melody, on the same synths as jingle.py.

It needs numpy and ffmpeg:
  python dance.py
"""

import jingle

# As (note, beats), like in jingle.py. src/client/Sounds.luau plays the same melody until this file is uploaded.
jingle.TUNE = [
    [(67, 0.5), (67, 0.5), (71, 1), (69, 0.5), (69, 0.5), (74, 1)],
    [(72, 0.5), (71, 0.5), (69, 0.5), (67, 0.5), (66, 1), (62, 1)],
    [(67, 0.5), (67, 0.5), (71, 1), (74, 0.5), (74, 0.5), (79, 1)],
    [(78, 0.5), (76, 0.5), (74, 0.5), (72, 0.5), (74, 2)],
    [(76, 0.5), (None, 0.5), (76, 0.5), (79, 0.5), (74, 0.5), (None, 0.5), (74, 0.5), (71, 0.5)],
    [(72, 0.5), (None, 0.5), (72, 0.5), (76, 0.5), (71, 1), (67, 1)],
    [(69, 0.5), (71, 0.5), (72, 0.5), (73, 0.5), (74, 1), (66, 1)],
    [(67, 1), (74, 1), (67, 1), (None, 1)],
]
G, C, D = (43, 47, 50), (48, 52, 55), (50, 54, 57)
jingle.CHORDS = [G, D, G, D, C, C, D, G]

jingle.save("caplings-dance.mp3", jingle.music(9, 0, ending=True))
