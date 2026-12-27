# `xud/nodes` — the transform hierarchy

**Door 1's scene graph as of §10.1.** A `Node` is a place, a turn and a size, hanging off a
parent. Nothing about it reaches the GPU on its own: `update` folds the dirty corners of a tree
into world matrices, and `draw` hands those matrices to the instanced model path (§10.3), so a
hundred tanks wearing one handle leave the frame as one draw call per piece, not one hundred.
There is no component model and no system schedule — the tree is a struct, the update is a call
the game makes, and the nodes that were not touched cost nothing.

```dux
root := nodes.make(math.Vec3.zero())
arm  := nodes.make(math.vec3(2.0, 0.0, 0.0))
nodes.attach(arm, root)
nodes.wear(arm, tank)

for !g.should_close() {
    nodes.spin(arm, math.Quat.from_yaw(seconds))
    nodes.update(root)
    g.begin_frame()
    nodes.draw(root)
    g.end_frame(cam)
}
```

`xud/game` binds and clears this shelf the way it binds `shapes`: `begin_frame` lets `draw`
record, `g.close()` lets every node go. A game that drives the renderer by hand calls
`nodes.bind(engine, kit, turn)` itself.

## The node

### `Node`

```dux
struct Node {
    position: math.Vec3, rotation: math.Quat, scale: math.Vec3,
    local: math.Mat4, world: math.Mat4,
    parent: *Node, first_child: *Node, next_sibling: *Node,
    mesh: model.MeshHandle, has_mesh: bool,
    tone: material.Material, visible: bool, dirty: bool,
    user: rawptr,
}
```

The whole state, in the open. `local` and `world` are what `update` wrote last — read them,
never write them. `user` rides along for whatever a game wants to hang off a node; the module
never reads it. Nodes are borrowed, not owned: `make` hands out a pointer from the shelf's own
blocks and the shelf gives them back whole at `clear`.

### `make`

```dux
fn make(position: math.Vec3) -> *Node
```

A node at `position`, wearing nothing, parentless, visible. The scale starts at one and the
rotation at identity.

### `attach`

```dux
fn attach(child: *Node, to: *Node)
```

The parent link, tied. `attach` takes a child out of no old parent — detach it first if it has
one — and marks the child dirty so the next `update` re-poses its whole subtree. Attaching a
node to itself, or to nothing, is refused.

### `detach`

```dux
fn detach(child: *Node)
```

The parent link, cut. The subtree comes away intact: the children keep hanging off the child,
and the pair is now a second tree with its own `update` and `draw`. A node with no parent is
left alone.

## The turn, the place, the size

### `place`

```dux
fn place(node: *Node, position: math.Vec3)
```

Says where a node stands, in its parent's space. The call marks the node dirty, which is all
`update` needs; the local matrix is composed translate · rotate · scale, the convention a
modelling tool exports.

### `spin`

```dux
fn spin(node: *Node, rotation: math.Quat)
```

Says which way a node faces, as a rotation off its parent's turn. Turns compose down the tree,
so a child of a yawing node yawing about its own axis is the yaw-pitch-roll chain the old demos
built by hand.

### `grow`

```dux
fn grow(node: *Node, scale: math.Vec3)
```

Says how big a node is, axis by axis. The scale rides down the tree with everything else, so a
grown parent grows its children — and a node's mesh, and its offsets.

### `wear`

```dux
fn wear(node: *Node, at: model.MeshHandle)
```

Hangs a model on the node — every piece of it, drawn at the node's world matrix. `model.nil()`
takes it off again: a handle that stands for nothing draws nothing.

### `painted`

```dux
fn painted(node: *Node, tone: material.Material)
```

Says which material to override the document's with; the default paints each piece in the tone
the file asked for. The override is per node, so two nodes wearing one handle can wear two
colours, and the batch table keeps their runs apart.

### `update`

```dux
fn update(root: *Node)
```

Folds the tree: a dirty node recomputes `local` and `world`, and its children recompute whether
or not they are dirty, because their parent moved. Clean corners of a still tree are skipped, so
the cost is one walk with the pruned branches left alone. Call it between frames, before
`draw`; the draw reads `world` exactly as `update` left it.

## Drawing

### `bind`

```dux
fn bind(gfx: *core.Gfx, spun: *kit.Kit5, turn: usize)
```

Says where the next `draw` records: the engine, the lit kit and the frame slot. `xud/game` calls
this inside `begin_frame`; a manual harness calls it once per frame the same way it opens the
kit's frame.

### `draw`

```dux
fn draw(root: *Node)
```

Walks the tree and records every visible node that wears a model. Nodes wearing the same piece
of the same model batch into one `model.field` call, so a forest of one handle costs one
instanced draw; the per-pose frustum cull (§10.3) still runs, and `stats.instances()` counts
what came. With nothing bound, or a null root, the call is quiet.

### `clear`

```dux
fn clear()
```

Every node the shelf ever handed out goes back at once. `xud/game.close()` runs it; pointers
into the tree are dust after this.

## Picking

### `Pick`

```dux
struct Pick {
    node: *Node,
    piece: usize,
    triangle: usize,
    t: f32,
    u: f32,
    v: f32,
    point: math.Vec3,
}
```

What a ray crossed: the node it hit first, which piece of its mesh and which triangle of that
piece, how far along the ray (`t`, in ray-direction units — multiply by the direction's length
for world distance), the triangle's texture coordinates at the crossing, and the world point
itself.

### `pick_ray`

```dux
fn pick_ray(root: *Node, ray: math.Ray) -> Option<Pick>
```

One walk of the tree, answered with the nearest triangle the ray crossed (§10.4). Each visible
node's piece boxes are tested in world space first — the same posed boxes the draw batches —
and only a box the ray enters pays for the narrow phase: the piece's vertices are read from
the host's copy of its buffer, taken through world, and crossed triangle by triangle. A node
hidden with `visible` is neither drawn nor picked; the ray needs no normalization, and `t`
comes back in its units.

The narrow phase asks `model.words` for the piece's vertices, which maps the mesh's staging
block — cheap per pick, not something to run a thousand times a frame. A game that only needs
"which crate is the cursor over" can answer it with `math.ray_hits_aabb` against the boxes and
never ask a triangle.

## Seeing it run

```
duxc run examples/models_yaw_pitch_roll.dux   # a gyroscope of nested nodes and a ring of tanks
duxc run examples/models_mesh_generation.dux  # authored meshes worn by nodes
duxc test xud/nodes.dux                       # the tree's own ring of unit tests
duxc run examples/core_3d_picking.dux         # rays answered with node, triangle, uv and point
```

## Not yet

Nodes are transforms and a mesh handle — no lights, no colliders of their own beyond the
pick's boxes, no camera hung on a bone; those are the rest of §10. A node with an animated model wears the file's bind pose: `play` and
`animate` still talk to `model.draw`, not through the hierarchy. The batch table holds
`BATCHES = 64` distinct (piece, material) runs a frame; a busier frame loses the overflow to
the cull's silence rather than corrupting what fit, and the same holds past 4096 poses of one
piece.
