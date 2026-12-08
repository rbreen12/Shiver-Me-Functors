# Installing and running Shiver Me Functors

Shiver Me Functors is a retro first-person shooter in OCaml. These steps take you from a fresh download to playing the game and running its tests. **Run every command from the repository root** (the folder that contains `dune-project`): the game loads `levels/` and `sounds/` by relative path.

## Supported systems

| System | Supported | Tested by the team |
| --- | --- | --- |
| macOS (Apple silicon and Intel) | Yes | Ryan Breen: macOS 14.3, Apple M3 Pro, OCaml 5.3.0 |
| Linux (Ubuntu or Debian) | Yes | Parth Mittal: Linux Ubuntu, Intel i7, OCaml 5.3.0 |
| Windows 11 | **[WESTON: "Yes (WSL 2)", "Yes (native opam)", or "Not tested"]** | Weston Clark: Windows 11, Intel i7, OCaml 5.4.0, **[WESTON: WSL 2 / native]** |

**OCaml 5.3.0 or newer is required.** The code uses `List.drop_while`, which was added to the standard library in OCaml 5.3. Older versions fail to compile with `Unbound value List.drop_while`. You also need **dune 3.17 or newer**.

## 1. System dependencies

**macOS:** install the Xcode command line tools if you don't have them (`xcode-select --install`), and opam (`brew install opam`).

**Ubuntu / Debian:** raylib needs the X11 and OpenGL development libraries:

```sh
sudo apt update
sudo apt install opam build-essential pkg-config \
  libgl1-mesa-dev libxcursor-dev libxi-dev libxinerama-dev libxrandr-dev
```

**Windows:** **[WESTON: keep ONE of the two options below and delete the other.]**

*Option A: WSL 2 (recommended).* In PowerShell as administrator, run `wsl --install`, restart, and open the Ubuntu app. Then follow the Ubuntu / Debian steps above and every later step inside Ubuntu. Windows 11 shows the game window and plays its sound through WSL 2 without extra setup.
**[WESTON: confirm the window opened and sound played, or note what you had to do.]**

*Option B: native opam.* Install opam for Windows: **[WESTON: exact command or installer you used, e.g. `winget install Git.Git OCaml.opam`]**. Then, in **[WESTON: PowerShell / the opam shell / Cygwin]**:

    opam init
    opam switch create smf 5.3.0
    **[WESTON: the command you use instead of `eval $(opam env --switch=smf)`, e.g. `(& opam env --switch=smf) -split '\r?\n' | ForEach-Object { Invoke-Expression $_ }`]**
    opam install dune ounit2 raylib ctypes

**[WESTON: any extra system packages raylib needed on Windows, or "none".]**
The commands in steps 3–5 are the same, except the broken-level example: **[WESTON: a Windows version of the `printf ... > /tmp/no_exit.txt` command, or just delete that example for Windows]**.

If no audio device is available, the game still runs, just without sound.

## 2. A fresh opam switch with the packages

```sh
opam init            # only the first time you use opam; answer yes to the prompts
opam switch create smf 5.3.0
eval $(opam env --switch=smf)
opam install dune ounit2 raylib ctypes
```

`raylib` builds the raylib C library from source, so the install takes a few minutes. `ctypes` is only needed by the FPS benchmark demo, but `dune build` builds the demos too.

## 3. Get the code

From the `source.zip` submission, unzip it and `cd` into the folder that contains `dune-project`. Or from GitHub:

```sh
git clone https://github.com/rbreen12/Shiver-Me-Functors.git
cd Shiver-Me-Functors
```

All levels (`levels/*.txt`) and sound effects (`sounds/*.wav`) are included; nothing else needs to be downloaded.

## 4. Build and test

```sh
dune build
dune test
```

`dune build` should print nothing. `dune test` runs the OUnit suites in `test/` (each ends with `OK`) and the Cram test `test/check.t`. A Cram failure would print a diff; no diff means it passed.

## 5. Try it

### Play the game

```sh
dune exec bin/main.exe
```

A 640×480 window opens on level 1, and the mouse is captured to turn the view.

| Action | Keys |
|---|---|
| Move and strafe | W A S D |
| Turn | Mouse, or the Left and Right arrow keys |
| Fire | Left click or Space |
| Switch weapon | Right click, or 1 (pistol) and 2 (cutlass) |
| Continue / restart on a status screen | Enter |
| Quit | Esc, or close the window |

**A short run to try:** in level 1, walk forward and turn right toward the deckhand (a pirate in a striped shirt) near the far wall.
1. Fire the pistol at it until it falls. You'll see recoil and a muzzle flash, and the ammo count at the bottom drops by one per shot.
2. Walk over the crate of cannonballs: the HUD shows a green "+N" and the ammo count goes up.
3. Find the glowing portal in the bottom-right corner and walk into it. A **LEVEL COMPLETE** screen appears; press Enter for level 2.

If an enemy brings your health to 0, a death screen appears and Enter restarts the level. Finishing level 4 shows a victory screen.

### Check a level file (no window)

```sh
dune exec bin/main.exe -- --check levels/level2.txt
```

This prints `OK`. To see an error, try a broken level:

```sh
printf '####\n#>.#\n####\n' > /tmp/no_exit.txt
dune exec bin/main.exe -- --check /tmp/no_exit.txt
```

That prints `Level has no exit (X)` and exits with status 1.

### Demos (optional)

| Command | What it shows |
|---|---|
| `dune exec demo/sprite_demo.exe` | A test level with enemy and crate sprites placed to check depth: one half behind a corner, two overlapping, one against a wall |
| `dune exec demo/hud_demo.exe` | The HUD on its own |
| `dune exec demo/fps_demo.exe -- --bench 4` | Benchmarks the drawing approach for 4 seconds per mode and prints frames per second |

## Troubleshooting

- **`Cannot read level file: levels/level1.txt`:** you're not in the repository root. `cd` to the folder with `dune-project` and run it again.
- **`Unbound value List.drop_while`:** your OCaml is older than 5.3. Create the switch in step 2 and run `eval $(opam env --switch=smf)` in the same terminal.
- **`Library "raylib" not found`:** run `eval $(opam env --switch=smf)` again, or rerun `opam install raylib`.
- **The mouse cursor disappears:** that's expected, because the game captures the mouse for turning. Press Esc to quit and get it back.

## Installation check by a teammate

As required, a teammate other than the author of these instructions followed them from a fresh clone and a fresh opam switch:

- **Tester:** **[TODO: name]**
- **Operating system:** **[TODO: e.g. macOS 15.1 / Ubuntu 24.04]**
- **OCaml version:** **[TODO: output of `ocaml -version`]**
- **Result:** **[TODO: e.g. "built, all tests passed, played level 1"]**
- **Changes made to these instructions as a result:** **[TODO, or "none"]**
