# Design notes

## How to run

Install the dependencies once (needs OCaml and opam):

```sh
opam install dune ounit2 raylib
```

Run these from the repo root. The game loads `levels/level1.txt` by a relative
path, so it has to be started from there.

| Command                                         | What it does                                          |
| ----------------------------------------------- | ----------------------------------------------------- |
| `dune build`                                    | build everything                                      |
| `dune exec bin/main.exe`                        | run the game                                          |
| `dune exec bin/main.exe -- --check <file>`      | check a level file: prints `OK` (exit 0) or the problem (exit 1), no window |
| `dune test`                                     | run the OUnit tests and the Cram tests in `test/check.t` |
| `dune exec demo/fps_demo.exe`                   | open the FPS test window                              |
| `dune exec demo/fps_demo.exe -- --bench 4`      | benchmark both draw modes for 4 s each                |

`Window` is still a stub (every function is `failwith "TODO"`), so
`bin/main.exe` builds but stops with a `TODO` failure as soon as it starts.
It will run once `Window` is implemented on top of raylib. Until then the demo
is the only thing that opens a window.

## Proposed: initial interfaces (pending team agreement)

- `Level` instead of `Map`, because a local `Map` module would shadow
  `Stdlib.Map`.
- `Raycaster` (pure) is separate from `Renderer` (drawing), so ray math can be
  tested and reused for hitscan and line of sight.
- Only `Window` touches the graphics library. If the library is too slow, only
  that module changes. The library itself is not chosen yet.
- `Renderer.draw` takes a `Game.t`, so its signature stays the same when enemies
  and items are added.
- Coordinates: one cell is 1.0 x 1.0, x grows right, y grows down. Angle 0 faces
  +x and increases clockwise on screen.

## Level file format

| Char            | Meaning                                  |
| --------------- | ---------------------------------------- |
| `#`             | stone wall                               |
| `%`             | wood wall                                |
| `.`             | floor                                    |
| `>` `<` `^` `v` | player spawn, facing right/left/up/down  |
| `D`             | deckhand spawn (floor)                   |
| `M`             | musketeer spawn (floor)                  |
| `+`             | health pickup (floor)                    |
| `a`             | ammo pickup (floor)                      |
| `X`             | exit (floor)                             |

Every level needs exactly one spawn and exactly one exit, and its border must
be all walls. `Level.entities` lists the enemy spawns and pickups at their cell
centers in reading order.

## Levels

In the order they are meant to be played; each one is harder than the last.

| File         | Idea                                                                         |
| ------------ | ---------------------------------------------------------------------------- |
| `level1.txt` | Below decks: one deckhand and one ammo pickup to learn moving and shooting.   |
| `level2.txt` | Cargo hold: wooden crates split the room, two deckhands and a musketeer guarding the exit. |
| `level3.txt` | Captain's deck: a maze of stone and crates with five of each enemy and musketeers covering the long lanes. |

## Graphics library and FPS test

- `raylib` (opam, 2.2.2), because unlike `Graphics` it reports held keys, so
  moving and turning together works.
- `demo/fps_demo.ml` opens a 640x480 window with vsync and the frame cap off. It
  measures two modes: 640 one-pixel wall strips per frame, like
  `Renderer.draw`, and a full 640x480 pixel upload per frame, which textured
  walls would need.
- After `opam install raylib`, `dune exec demo/fps_demo.exe -- --bench 4` runs
  each mode for 4 seconds and prints the averages. Without `--bench`, Tab
  switches modes and the keys being held are shown at the top.

| Machine                          | Strips fps | Upload fps |
| -------------------------------- | ---------- | ---------- |
| Parth (i7-1255U, Iris Xe, Linux) | 1678       | 778        |
| Ryan  (Mac M3 Pro)               | 3954       | 1579       |
| Weston  (i7, 8 Core, Windows)    | 501        | 764        |

## enemies and weapons interface

- `Enemy.t` is one abstract type for every kind (`Deckhand`, `Musketeer`), so
  `Game` steps, damages, and draws them all the same way. Each kind's behavior
  and extra state, like a musketeer's reload time, stay inside `enemy.ml`.
- `Enemy.step` returns the enemy and the damage it dealt to the player that
  step, so `Game` only has to subtract it from the player's health.
- Dead enemies stay in the list as corpses, so list indices stay stable and the
  renderer can still draw them.
- `Weapon.hitscan` takes the enemy list and returns the index of the enemy hit,
  using `Raycaster.cast` to stop shots at walls. `Game` then calls
  `Enemy.damage` on that enemy. `Weapon` depends on `Enemy`, never the other way.
- For sprites the renderer uses `Enemy.kind`, `Enemy.frame`, `Enemy.pos` and
  `Enemy.radius`, and hides columns behind walls using the distances from
  `Raycaster.cast_screen`.
- `Enemy.radius` is 0.3 cells for now, a little bigger than the player.
- The two enemy kinds are the examples from MS1. The `frame` states and the
  weapon kinds (`Cutlass`, `Pistol`) are placeholders to change: MS1 does not
  name the player's weapons, and there is no sprite art yet to match frames to.

Changes these will need later, not in this PR:

- `Input` gets a `fire` key, and maybe a key to switch weapons.
- `Game.t` gets the enemy list, the player's health, and the weapon.
- The level format gets characters for enemy spawns (for example `d` deckhand,
  `m` musketeer), pickups, and the exit.
- `Renderer.draw` draws enemy sprites after the walls.
- `Weapon` gets a way to add ammo once pickups are designed.

## MS3 interfaces (proposed, pending team agreement)

- `Input.t` gets `fire`, held with Space.
- `Level` names what spawns where with its own `entity` type (`Deckhand`,
  `Musketeer`, `Health`, `Ammo`) instead of building `Enemy.t` values, since
  `Enemy` already depends on `Level`. `Level.entities` lists them at their cell
  centers in reading order, and `Game.init` turns them into enemies and
  pickups.
- `Level.is_exit` says whether a point is in the exit cell. A level must have
  exactly one exit, so `No_exit` and `Extra_exit` join the parse errors.
- New level characters, all floor cells:

  | Char | Meaning   |
  | ---- | --------- |
  | `D`  | deckhand  |
  | `M`  | musketeer |
  | `+`  | health    |
  | `a`  | ammo      |
  | `X`  | exit      |

- `Pickup` is a new module like `Enemy`: `make`, `kind`, `pos`, `radius`,
  `touches` (is the player close enough to collect it), and `apply` (the
  player's new health and weapon). `Game` removes a pickup once applied.
- `Weapon.add_ammo` adds shots for ammo pickups and leaves a cutlass unchanged.
- `Game` exposes what the renderer and HUD read: `enemies`, `pickups`,
  `health`, `weapon`, and `status` (`Playing`, `Level_complete`, `Dead`). The
  player starts with `Game.max_health` and a pistol.
- `Game.next_level` starts the next level but keeps health and the weapon, so
  ammo carries over. Once `status` is not `Playing`, `step` returns the state
  unchanged.
- `Sprite` (projection and column visibility) is proposed separately in #43.

## Pickup and exit sprites

- `Renderer.sprite` carries its own `radius` and `height` instead of always
  using `Enemy.radius` and `sprite_height`, so a crate can be smaller than an
  enemy. Enemies still use `Enemy.radius` and `sprite_height`.
- Pickups are drawn with `Sprite_art.health_crate` and `ammo_crate`. Their
  height keeps the art's pixels square (16 x 12 art at radius 0.3 is 0.45 cells
  tall). They have no animation, so their `frame` is always `Idle`.
- `Renderer.draw` draws `Renderer.game_sprites`: every enemy, corpses included,
  then every uncollected pickup. It reads `Game.enemies` and `Game.pickups`, so
  it needs `Game` implemented (#57) before `main.exe` runs.
- Proposed interface addition (pending team agreement): `Level.exit_pos`, the
  center of the exit cell, next to `is_exit`. The renderer needs it to draw the
  exit; nothing else changes in `Level`.
- The exit is drawn as `Sprite_art.exit_ladder`, a rope ladder with a green
  flag, as tall as a wall and 0.4 cells wide on each side.
