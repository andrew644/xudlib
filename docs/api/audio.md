# `xud/audio` — the engine, the buses, the sounds

**M9's door 1 (§12).** miniaudio runs the whole device side on its own thread; this door
owns one engine and three buses — `sfx`, `music`, `ui` — because miniaudio 0.11 has no bus
API of its own, so the bus gains and mutes are kept here and folded into every sound's
volume at the call that sets it. No device is not a crash: `audio.start()` answers
`Error::Unsupported("audio")` and the game plays on silently, exactly as §12's fallback
row demands. `XUD_AUDIO=null` forces the null backend — real thread, real mixing, silence
into the void — which is how the CI box without a sound card exercises the whole door.

```dux
match audio.start() {
    Ok(()) => {
        foot = audio.load("assets/step.wav")?          // decoded whole, sfx bus
        tune = audio.play_music("assets/theme.ogg")?   // streamed, music bus
    },
    Err(why) => {},                                     // no device; play silent
}

audio.listen(camera.position)           // the listener is the camera, every frame
audio.play_at(foot, math.Vec3 { x: 4.0, y: 0.0, z: 1.0 })
audio.set_bus_gain(audio.Bus.MUSIC, 0.6)
audio.mute(audio.Bus.UI, true)
audio.close()                           // before graphics teardown; a no-op if never started
```

## Starting and stopping

### `start`

```dux
fn start() -> Result<(), error.Error>
```

Wakes the engine on the default device. Answers `Error::Unsupported("audio")` when there is
no device — the game continues, every call below becomes a no-op, and nothing else about
the frame changes. Idempotent: a second `start()` answers `Ok` and wakes nothing new.

### `close`

```dux
fn close()
```

Stops every voice, uninits the engine and the context, frees the voice table. A no-op if
the engine was never woken. `xud/game`'s `close()` calls it first, before the graphics
teardown, per §12.

## Loading

### `load`

```dux
fn load(path: string) -> Result<Snd, error.Error>
```

Reads a .wav/.ogg/.mp3 through miniaudio's decoding, whole into memory, on the `sfx` bus.
No async loading in v1; the load happens here, at load time, not at the first play.
`Error::Malformed(path)` when the file will not decode; `Error::Unsupported("audio")`
before `start()`.

### `play_music`

```dux
fn play_music(path: string) -> Result<Snd, error.Error>
```

The same doorway on the `music` bus, streamed instead of decoded — miniaudio's resource
manager reads the file in ring-buffered chunks on the engine's own thread, so length costs
memory nothing.

### `bury`

```dux
fn bury(snd: Snd)
```

Stops a sound and takes its voice — memory and decoder — away. Handles are slots; a buried
slot answers every query with nothing and may be handed out again by a later load.

## Playing

### `play`

```dux
fn play(snd: Snd)
```

Rewinds to the start and starts — re-triggering a playing sound restarts it, which is what
a footstep wants.

### `play_at`

```dux
fn play_at(snd: Snd, at: math.Vec3)
```

`put` and `play` together: the sound lands at that point of the world and starts.

### `stop`

```dux
fn stop(snd: Snd)
```

Stills a voice where it stands; a later `play` rewinds.

### `playing`

```dux
fn playing(snd: Snd) -> bool
```

Whether the voice is running. A sound that played to its end answers false; so does a
handle that was never played or has been buried.

### `length`

```dux
fn length(snd: Snd) -> u64
```

PCM frames to the end of the sound — 48000 to the second at the default rate.

### `cursor`

```dux
fn cursor(snd: Snd) -> u64
```

PCM frames played since the sound started.

### `set_gain`

```dux
fn set_gain(snd: Snd, gain: f32)
```

The sound's own loudness. The volume that reaches the speaker is this times the bus gain,
times the distance fade for placed sounds.

## Spatial

Distance is faded by `1 / (1 + d² / r²)` — one at the ear, half at the radius, a tenth at
three radii (§12's row), computed here rather than in miniaudio's attenuation models so
the formula is the one the design names.

### `put`

```dux
fn put(snd: Snd, at: math.Vec3)
```

Parks a sound at a point of the world, fades it by its distance from the ear, and leaves
it there. A sound never `put` plays at full strength wherever the ear is.

### `listen`

```dux
fn listen(eye: math.Vec3)
```

Moves the ear. The listener is the camera; call it every frame before anything fades.

### `set_radius`

```dux
fn set_radius(around: f32)
```

The distance at which a placed sound has faded to half its gain. The default is 100
world units.

## Buses

### `Bus`

The three buses a sound can belong to: `Bus.SFX`, `Bus.MUSIC`, `Bus.UI`.

### `Snd`

A loaded sound — a slot in the engine's voice table. Handles are copyable; two handles to
one slot are two names for the same voice.

### `set_bus_gain`

```dux
fn set_bus_gain(bus: Bus, gain: f32)
```

The bus's loudness, folded into every voice on it. A game that wants the music half as
loud again calls `set_bus_gain(Bus.MUSIC, 0.5)` once and touches no sound.

### `mute`

```dux
fn mute(bus: Bus, quiet: bool)
```

Gains and mutes live on this side of the door and are folded into every voice's volume
when they change, because miniaudio 0.11 has no bus to hold them.
