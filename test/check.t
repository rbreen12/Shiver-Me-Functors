The level checker prints OK and exits 0 for a valid level, or prints the
problem and exits 1. It never opens a window.

  $ check () { ../bin/main.exe --check "$@"; }

A valid level:

  $ cat > good.txt <<'LEVEL'
  > ######
  > #>D+X#
  > #.Ma.#
  > ######
  > LEVEL
  $ check good.txt
  OK

A missing file:

  $ check no_such_level.txt
  Cannot read level file: no_such_level.txt: No such file or directory
  [1]

A level whose lines are different lengths:

  $ printf '####\n#>X\n####\n' > ragged.txt
  $ check ragged.txt
  Line 2 has 3 characters, but line 1 has 4; every line must be the same length
  [1]

A character that is not part of the format:

  $ printf '####\n#>?#\n#X.#\n####\n' > unknown.txt
  $ check unknown.txt
  Unknown character '?' at line 2, column 3 (expected one of # % . > < ^ v D M + a X)
  [1]

No player spawn:

  $ printf '####\n#.X#\n####\n' > no_spawn.txt
  $ check no_spawn.txt
  Level has no player spawn (one of > < ^ v)
  [1]

No exit:

  $ printf '####\n#>.#\n####\n' > no_exit.txt
  $ check no_exit.txt
  Level has no exit (X)
  [1]

Two exits:

  $ printf '#####\n#>X.#\n#..X#\n#####\n' > two_exits.txt
  $ check two_exits.txt
  Second exit at line 3, column 4; a level needs exactly one
  [1]

A gap in the outer wall:

  $ printf '#.##\n#>X#\n####\n' > open.txt
  $ check open.txt
  Border cell at line 1, column 2 is not a wall; the level must be enclosed by walls
  [1]

Bad arguments print usage and exit 2:

  $ ../bin/main.exe --check
  usage: main.exe [--check <level file>]
  [2]

Every level shipped in levels/ passes, so a broken level fails dune test:

  $ for f in ../levels/*.txt; do printf '%s: ' "$(basename "$f")"; check "$f"; done
  level1.txt: OK
  level2.txt: OK
  level3.txt: OK
  level4.txt: OK
  sprite_test.txt: OK
