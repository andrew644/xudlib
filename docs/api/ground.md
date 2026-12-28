# `xud/ground` — heightfields, the mesh they author, the height they answer

**§10.4's ground.** A heightfield is a grid of `f32`s the game owns — `columns` by `rows`,
`cell_size` apiece, the first corner standing at the origin and the ground running from there
into `+x, +z`. The module reads the grid (`ground_y`, `normal_at`), turns it into vertices
(`words`, `mesh`) and reports its extent (`bounds`). It keeps nothing: no registry, no global
ground, no allocation the game has to undo beyond what it made itself.

```dux
heights := ground.hills(65, 65, 1.0, 5.0)
field := ground.Field { heights: heights, columns: 65, rows: 65, cell_size: 1.0 }
rows := ground.words(&field)
land := model.author("made/ground", rows, material.pbr(tone, 0.0, 0.9)).unwrap()
free(rows)

g.walk_on(&field)
feet := g.ground_y(12.0, 30.0)
```

A `Field` is a view onto the game's heights, so it is passed by pointer everywhere: nothing
copies a slice header behind the game's back, and the heights must outlive everything reading
them. `model.author` copies the vertices it is given, so `rows` is the game's to free the moment
the mesh is filed; the heights are not — `ground_y` keeps reading them.

## The field

### `Field`

```dux
struct Field {
    heights: []f32,
    columns: usize,
    rows: usize,
    cell_size: f32,
}
```

`heights` is the grid in row-major order, `row * columns + column`, `columns * rows` of them.
Cell `(column, row)` stands at world `(column * cell_size, row * cell_size)` and the height
written there is the ground's `y`. `hills` is the shelf's own maker of one; a game reading a
`.raw` or generating its own noise fills the same grid.

### `hills`

```dux
fn hills(columns: usize, rows: usize, cell_size: f32, tall: f32) -> []f32
```

Three wrapped sines over a plane the size of the field, `tall` the height they swing between —
for a game that wants hills without writing the weather itself. The answer is the caller's to
free, and it is normally the `heights` of a `Field`.

## Reading the ground

### `ground_y`

```dux
fn ground_y(land: *Field, x: f32, z: f32) -> Option<f32>
```

Bilinear between the four heights standing around the place, or `None` outside the field's own
ground — a place past the last row of cells has no ground under it, and a walking game is told
so rather than handed the edge's height. This is exactly the surface `words` builds: read at a
corner and it answers that corner's height, read between and the mesh's triangle is flat there.

### `plain_y`

```dux
fn plain_y(land: *Field, x: f32, z: f32) -> f32
```

The same reading with the field's edge for an answer: the height of the nearest corner the grid
has, clamped on both axes. For the vertex of a surface standing on the last cell, where
bilinear has no row to read; never `None`, which is what the mesh's own border wants.

### `normal_at`

```dux
fn normal_at(land: *Field, x: f32, z: f32) -> math.Vec3
```

The slope answered as a unit normal, from the four `plain_y` readings one cell away on each
side. What a ball rolls along and what a turret stands upright on; unit length even on the
steepest cell the grid can make.

## Drawing the ground

### `words`

```dux
fn words(land: *Field) -> []f32
```

The field as §8.10 vertices — fourteen words apiece, position, normal, uv, then the joints and
weights the ground does not use, zeroed. Two triangles a cell, the face's own normal on each
vertex (so the ground reads as the mesh, not as a blurred version of it), and uv running 0 to 1
across the whole field so one tiling covers it. The answer belongs to the caller: `model.author`
copies it, and `free` it after.

### `mesh`

```dux
fn mesh(land: *Field, name: string, tone: material.Material) -> Result<model.MeshHandle, error.Error>
```

Both halves at once: `words` authored under `name` and answered as a handle a node can wear.
The name is filed like any authored mesh, so asking twice pays once and the words are freed on
the way out.

### `bounds`

```dux
fn bounds(land: *Field) -> math.AABB
```

The field's own box: the plane it stands on in `x` and `z`, the lowest and highest height in
`y`. For a cull, a shadow cascade sized to the level, or a spawn place that must be inside the
ground.

## Seeing it run

```
duxc run examples/models_heightmap_rendering.dux   # the ground authored, drawn, and walked on
duxc test xud/ground.dux                           # bilinear, borders, vertices, normals
```

## Not yet

The grid is a rectangle of cells at one scale; cracks (level-of-detail), hole masks, and
painting several materials onto one field (§8.9's splat) are past 1.0's bar. There is no loader
for a heightmap off the disk — `hills` and the game's own generators write the grid, and reading
a raw file into `makes(f32, …)` is three lines of `std/fs` a game can write while the shelf's
own loader (§12) grows the format.
