# xudlib design · §12 Audio

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§12**.

## 12. Audio

Audio is in v1 (R7) on `miniaudio` (R3 vendors the header). It is still the last milestone — it is
the subsystem a game can go a week without and the one nobody wants to debug at 2 a.m. — but nothing
in it is provisional any more, and the callback that used to gate streaming exists once M0 lands.

| Piece | v1 decision |
|---|---|
| Backend | `miniaudio` through cinterop; `ma_engine_init` picks ALSA/PipeWire/JACK/Pulse off this box |
| Fallback | none. No device is an `Error::Unsupported("audio")` from `audio.start()`, and the game runs silently |
| Sounds | `audio.load("shoot.wav") -> Result<SndHandle, Error>` → decoded PCM in one device-local buffer, played on the `sfx` bus |
| Streaming | a ring of PCM blocks refilled by a data callback — **in v1**, because M0 delivers the callback item. Music does not have to fit in memory |
| Spatial | `sound.play_at(handle, position, gain)`, listener = camera; distance attenuation `1/(1+d²/r²)`, an optional low-pass at range |
| Buses | three: `sfx`, `music`, `ui`, each with a master gain and a mute (`g.set_bus_gain(..)`) |
| Door-1 API | `audio.start()`, `snd := audio.load(..)`, `g.play(snd)`, `g.play_at(snd, pos)`, `g.set_gain(snd, 0.5)`, `g.stop(snd)`, `g.play_music(path)`, `audio.close()` |

Two rules. Audio runs on its own thread inside miniaudio, so §8.14's single-thread rule is written
as *recording and submission* — audio is the acknowledged exception and it never touches a
`VkDevice`. And `audio.close()` runs before the graphics teardown in `g.close()`, because a mixer
callback that outlives the buffers it reads is a crash on the player's machine rather than in the
debugger.

---

