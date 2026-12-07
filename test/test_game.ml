open OUnit2
open Smf_core

(** A 5 x 4 room with the player spawning at (1.5, 1.5) facing right and the
    exit at (3.5, 2.5). *)
let room =
  match Level.parse "#####\n#>..#\n#..X#\n#####\n" with
  | Ok l -> l
  | Error e -> failwith (Level.error_to_string e)

let forward = { Input.none with forward = true }

let player_printer p =
  let v = Player.pos p in
  Printf.sprintf "(%g, %g) angle %g" v.x v.y (Player.angle p)

(** [assert_same_player expected actual] checks the two players have exactly the
    same position and angle. *)
let assert_same_player expected actual =
  assert_equal expected actual ~printer:player_printer ~cmp:(fun a b ->
      Player.pos a = Player.pos b && Player.angle a = Player.angle b)

let tests =
  [
    ( "init spawns the player from the level" >:: fun _ ->
      let g = Game.init room in
      assert_same_player (Player.spawn room) (Game.player g) );
    ( "init keeps the level" >:: fun _ ->
      assert_bool "same level" (Game.level (Game.init room) == room) );
    ( "step with no input leaves the player unchanged" >:: fun _ ->
      let g = Game.init room in
      assert_same_player (Game.player g)
        (Game.player (Game.step Input.none ~dt:0.1 g)) );
    ( "step advances the player like Player.step" >:: fun _ ->
      let g = Game.init room in
      assert_same_player
        (Player.step room forward ~dt:0.1 (Game.player g))
        (Game.player (Game.step forward ~dt:0.1 g)) );
    ( "step actually moves the player" >:: fun _ ->
      let g = Game.init room in
      let before = Player.pos (Game.player g) in
      let after = Player.pos (Game.player (Game.step forward ~dt:0.1 g)) in
      assert_bool "moved right" (after.x > before.x) );
    ( "step keeps the level" >:: fun _ ->
      let g = Game.init room in
      assert_bool "same level" (Game.level (Game.step forward ~dt:0.1 g) == room)
    );
  ]

(** [parse text] is the level in [text]. Fails if it does not parse. *)
let parse text =
  match Level.parse text with
  | Ok l -> l
  | Error e -> failwith (Level.error_to_string e)

let fire = { Input.none with fire = true }

(** [repeat n f x] applies [f] to [x] [n] times. *)
let rec repeat n f x = if n = 0 then x else repeat (n - 1) f (f x)

(** [ammo g] is how many shots the player's weapon holds. *)
let ammo g =
  match Weapon.ammo (Game.weapon g) with
  | Some n -> n
  | None -> assert_failure "expected a weapon that uses ammo"

let int_eq = assert_equal ~printer:string_of_int

(** Every entity character, in reading order: a deckhand, a health pickup, an
    ammo pickup, and a musketeer. *)
let everything = parse "#######\n#>D+aM#\n#....X#\n#######"

(** A long hall with the player at (1.5, 1.5) facing a deckhand at (7.5, 1.5),
    six cells straight ahead. *)
let hall = parse "#########\n#>.....D#\n#......X#\n#########"

(** The player at (1.5, 1.5) with an ammo pickup in the next cell to the right.
*)
let ammo_ahead = parse "######\n#>a.X#\n######"

(** A deckhand one cell to the right of the player, so it reaches the player
    almost at once. *)
let next_to_deckhand = parse "#####\n#>D.#\n#..X#\n#####"

(** The player surrounded by deckhands. *)
let surrounded = parse "#####\n#DDD#\n#D>D#\n#DDX#\n#####"

(** A deckhand far from the player and a pickup the player is not touching. *)
let quiet = parse "#########\n#>.a...D#\n#......X#\n#########"

let deckhand_health =
  Enemy.health (Enemy.make Deckhand ~pos:{ x = 0.5; y = 0.5 })

(** [only_enemy g] is the one enemy in [g]. *)
let only_enemy g =
  match Game.enemies g with
  | [ e ] -> e
  | es ->
      assert_failure
        (Printf.sprintf "expected 1 enemy, got %d" (List.length es))

(** [shoot_and_wait g] is [g] after firing once and then waiting out the
    cooldown. *)
let shoot_and_wait g =
  g |> Game.step fire ~dt:0.01 |> Game.step Input.none ~dt:0.6

let combat_tests =
  [
    ( "init makes one enemy per spawn, in order" >:: fun _ ->
      let es = Game.enemies (Game.init everything) in
      assert_equal [ Enemy.Deckhand; Musketeer ] (List.map Enemy.kind es);
      assert_equal
        [ { Vec.x = 2.5; y = 1.5 }; { x = 5.5; y = 1.5 } ]
        (List.map Enemy.pos es) );
    ( "init makes one pickup per pickup, in order" >:: fun _ ->
      let ps = Game.pickups (Game.init everything) in
      assert_equal [ Pickup.Health; Ammo ] (List.map Pickup.kind ps);
      assert_equal
        [ { Vec.x = 3.5; y = 1.5 }; { x = 4.5; y = 1.5 } ]
        (List.map Pickup.pos ps) );
    ( "init starts at full health with a loaded pistol" >:: fun _ ->
      let g = Game.init room in
      int_eq Game.max_health (Game.health g);
      assert_equal Weapon.Pistol (Weapon.kind (Game.weapon g));
      assert_bool "has ammo" (ammo g > 0) );
    ( "init with no entities has no enemies or pickups" >:: fun _ ->
      let g = Game.init room in
      int_eq 0 (List.length (Game.enemies g));
      int_eq 0 (List.length (Game.pickups g)) );
    ( "firing uses one shot" >:: fun _ ->
      let g = Game.init room in
      int_eq (ammo g - 1) (ammo (Game.step fire ~dt:0.01 g)) );
    ( "holding fire waits for the cooldown" >:: fun _ ->
      let g = Game.init room in
      int_eq (ammo g - 1) (ammo (repeat 3 (Game.step fire ~dt:0.01) g)) );
    ( "holding fire shoots again after the cooldown" >:: fun _ ->
      let g = Game.init room in
      int_eq (ammo g - 2) (ammo (repeat 2 shoot_and_wait g)) );
    ( "a shot damages the enemy in front" >:: fun _ ->
      let g = Game.step fire ~dt:0.01 (Game.init hall) in
      int_eq
        (deckhand_health - Weapon.damage (Game.weapon g))
        (Enemy.health (only_enemy g)) );
    ( "a deckhand dies after a known number of shots" >:: fun _ ->
      let g = Game.init hall in
      let dmg = Weapon.damage (Game.weapon g) in
      let shots = (deckhand_health + dmg - 1) / dmg in
      let almost = repeat (shots - 1) shoot_and_wait g in
      assert_bool "alive one shot before"
        (not (Enemy.is_dead (only_enemy almost)));
      assert_bool "dead" (Enemy.is_dead (only_enemy (shoot_and_wait almost))) );
    ( "not firing leaves the enemy unhurt" >:: fun _ ->
      let g = Game.step Input.none ~dt:0.01 (Game.init hall) in
      int_eq deckhand_health (Enemy.health (only_enemy g)) );
    ( "a deckhand next to the player lowers its health" >:: fun _ ->
      let g =
        repeat 10 (Game.step Input.none ~dt:0.1) (Game.init next_to_deckhand)
      in
      assert_bool "hurt" (Game.health g < Game.max_health) );
    ( "health never goes below 0" >:: fun _ ->
      let g =
        repeat 200 (Game.step Input.none ~dt:0.1) (Game.init surrounded)
      in
      int_eq 0 (Game.health g) );
    ( "walking onto a pickup collects it once" >:: fun _ ->
      let g = Game.init ammo_ahead in
      let start = ammo g in
      let rec walk g n =
        if Game.pickups g = [] || n = 0 then g
        else walk (Game.step forward ~dt:0.05 g) (n - 1)
      in
      let g = walk g 40 in
      int_eq 0 (List.length (Game.pickups g));
      assert_bool "more ammo" (ammo g > start);
      int_eq (ammo g) (ammo (repeat 10 (Game.step forward ~dt:0.05) g)) );
    ( "no input changes nothing except the enemies" >:: fun _ ->
      let g = Game.init quiet in
      let g' = Game.step Input.none ~dt:0.1 g in
      assert_same_player (Game.player g) (Game.player g');
      int_eq (ammo g) (ammo g');
      int_eq (Game.health g) (Game.health g');
      int_eq 1 (List.length (Game.pickups g'));
      assert_bool "deckhand charged"
        (Enemy.pos (only_enemy g) <> Enemy.pos (only_enemy g')) );
  ]

let pistol_key = { Input.none with pistol = true }
let cutlass_key = { Input.none with cutlass = true }
let kind g = Weapon.kind (Game.weapon g)
let swap = { Input.none with swap = true }

let switch_tests =
  [
    ( "a right click switches to the cutlass" >:: fun _ ->
      assert_equal Weapon.Cutlass
        (kind (Game.step swap ~dt:0.01 (Game.init room))) );
    ( "a second right click switches back" >:: fun _ ->
      let g = Game.step swap ~dt:0.01 (Game.init room) in
      assert_equal Weapon.Pistol (kind (Game.step swap ~dt:0.01 g)) );
    ( "a held number key wins over a right click" >:: fun _ ->
      let g = Game.init room in
      assert_equal Weapon.Pistol
        (kind (Game.step { swap with pistol = true } ~dt:0.01 g));
      assert_equal Weapon.Cutlass
        (kind (Game.step { swap with cutlass = true } ~dt:0.01 g)) );
    ( "2 switches to the cutlass" >:: fun _ ->
      assert_equal Weapon.Cutlass
        (kind (Game.step cutlass_key ~dt:0.01 (Game.init room))) );
    ( "1 switches back to the pistol" >:: fun _ ->
      let g = Game.step cutlass_key ~dt:0.01 (Game.init room) in
      assert_equal Weapon.Pistol (kind (Game.step pistol_key ~dt:0.01 g)) );
    ( "holding both keys keeps the pistol" >:: fun _ ->
      let both = { Input.none with pistol = true; cutlass = true } in
      assert_equal Weapon.Pistol
        (kind (Game.step both ~dt:0.01 (Game.init room))) );
    ( "switching keeps pistol ammo" >:: fun _ ->
      let g = shoot_and_wait (Game.init room) in
      let back =
        g
        |> Game.step cutlass_key ~dt:0.01
        |> Game.step Input.none ~dt:0.5
        |> Game.step pistol_key ~dt:0.01
      in
      int_eq (ammo g) (ammo back) );
    ( "swinging the cutlass uses no pistol ammo" >:: fun _ ->
      let g = Game.init room in
      let swing = { Input.none with cutlass = true; fire = true } in
      let back =
        g |> repeat 3 (Game.step swing ~dt:0.5) |> Game.step pistol_key ~dt:0.01
      in
      int_eq (ammo g) (ammo back) );
    ( "ammo picked up with the cutlass out goes to the pistol" >:: fun _ ->
      let g = Game.init ammo_ahead in
      let start = ammo g in
      let walk = { forward with cutlass = true } in
      let rec go g n =
        if Game.pickups g = [] || n = 0 then g
        else go (Game.step walk ~dt:0.05 g) (n - 1)
      in
      let g = go g 40 in
      int_eq 0 (List.length (Game.pickups g));
      assert_bool "more pistol ammo"
        (ammo (Game.step pistol_key ~dt:0.01 g) > start) );
    ( "the cutlass misses an enemy beyond its range" >:: fun _ ->
      let swing = { Input.none with cutlass = true; fire = true } in
      let g = Game.step swing ~dt:0.01 (Game.init hall) in
      int_eq deckhand_health (Enemy.health (only_enemy g)) );
    ( "the cutlass hits an enemy within its range" >:: fun _ ->
      let swing = { Input.none with cutlass = true; fire = true } in
      let g = Game.step swing ~dt:0.01 (Game.init next_to_deckhand) in
      int_eq
        (deckhand_health - Weapon.damage (Game.weapon g))
        (Enemy.health (only_enemy g)) );
  ]

let status_printer = function
  | Game.Playing -> "Playing"
  | Level_complete -> "Level_complete"
  | Dead -> "Dead"

let status_eq = assert_equal ~printer:status_printer

(** The player at (1.5, 1.5) facing an exit two cells to the right. *)
let exit_ahead = parse "#####\n#>.X#\n#####"

(** [until_not_playing input g] steps [g] holding [input] 0.05 s at a time until
    its status is not [Playing]. Fails after 30 seconds. *)
let until_not_playing input g =
  let rec go g n =
    if Game.status g <> Playing then g
    else if n = 0 then assert_failure "status never changed"
    else go (Game.step input ~dt:0.05 g) (n - 1)
  in
  go g 600

let status_tests =
  [
    ( "a new game is playing" >:: fun _ ->
      status_eq Playing (Game.status (Game.init exit_ahead)) );
    ( "walking into the exit completes the level" >:: fun _ ->
      let g = until_not_playing forward (Game.init exit_ahead) in
      status_eq Level_complete (Game.status g) );
    ( "health reaching 0 is dead" >:: fun _ ->
      let g = until_not_playing Input.none (Game.init surrounded) in
      status_eq Dead (Game.status g);
      int_eq 0 (Game.health g) );
    ( "input after death does nothing" >:: fun _ ->
      let g = until_not_playing Input.none (Game.init surrounded) in
      assert_bool "same state" (Game.step forward ~dt:0.1 g == g) );
    ( "next_level keeps health and ammo" >:: fun _ ->
      let g = repeat 10 (Game.step fire ~dt:0.1) (Game.init next_to_deckhand) in
      assert_bool "hurt first" (Game.health g < Game.max_health);
      let g' = Game.next_level room g in
      int_eq (Game.health g) (Game.health g');
      int_eq (ammo g) (ammo g');
      status_eq Playing (Game.status g') );
  ]

let () =
  run_test_tt_main
    ("game" >::: tests @ combat_tests @ switch_tests @ status_tests)
