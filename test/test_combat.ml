open OUnit2
open Smf_core

(** [level_of rows] parses [rows] as a level file and fails the test if the
    level is malformed. *)
let level_of rows =
  match Level.parse (String.concat "\n" rows) with
  | Ok l -> l
  | Error e -> failwith (Level.error_to_string e)

(** [pillar] is a room with one stone wall cell at row 3, col 3. Row 1 is an
    open corridor. Along row 3 the pillar's west face is the line x = 3. *)
let pillar =
  level_of
    [
      "#########";
      "#>......#";
      "#.......#";
      "#..#....#";
      "#......X#";
      "#########";
    ]

(** [open_room] is [pillar] without the pillar, to check that a test shot fails
    because of the wall and not because of range. *)
let open_room =
  level_of
    [
      "#########";
      "#>......#";
      "#.......#";
      "#.......#";
      "#......X#";
      "#########";
    ]

let point (x : float) (y : float) : Vec.t = { Vec.x; Vec.y }
let enemy x y = Enemy.make Enemy.Musketeer ~pos:(point x y)

(** [shoot level x y enemies] is the index of the enemy hit by a pistol shot
    fired due east (angle 0) from [(x, y)], or [None] if nothing is hit. *)
let shoot level x y enemies =
  let pistol = Weapon.make Weapon.Pistol ~ammo:10 in
  Weapon.hitscan level pistol ~origin:(point x y) ~angle:0. enemies

let hit_to_string h =
  match h with None -> "None" | Some i -> "Some " ^ string_of_int i

let hitscan_tests =
  [
    (* The wall is 1.5 cells east; the enemy is 3 cells east, behind it. *)
    ( "enemy behind a wall is not hit" >:: fun _ ->
      assert_equal ~printer:hit_to_string None
        (shoot pillar 1.5 3.5 [ enemy 4.5 3.5 ]) );
    (* Same shot with no wall, so the test above fails because of the wall
       and not because the pistol's range is too short. *)
    ( "same enemy is hit with no wall" >:: fun _ ->
      assert_equal ~printer:hit_to_string (Some 0)
        (shoot open_room 1.5 3.5 [ enemy 4.5 3.5 ]) );
    ( "enemy in front of a wall is hit" >:: fun _ ->
      assert_equal ~printer:hit_to_string (Some 0)
        (shoot pillar 1.5 3.5 [ enemy 2.5 3.5 ]) );
    ( "only the enemy in front of the wall is hit" >:: fun _ ->
      assert_equal ~printer:hit_to_string (Some 1)
        (shoot pillar 1.5 3.5 [ enemy 4.5 3.5; enemy 2.5 3.5 ]) );
    (* The nearer enemy is second in the list. *)
    ( "nearer of two enemies in a line is hit" >:: fun _ ->
      assert_equal ~printer:hit_to_string (Some 1)
        (shoot pillar 1.5 1.5 [ enemy 3.5 1.5; enemy 2.5 1.5 ]) );
    ( "dead enemy does not block the one behind it" >:: fun _ ->
      let dead = Enemy.damage 1_000_000 (enemy 2.5 1.5) in
      assert_equal ~printer:hit_to_string (Some 1)
        (shoot pillar 1.5 1.5 [ dead; enemy 3.5 1.5 ]) );
  ]

let sees_tests =
  [
    ( "wall between the two points" >:: fun _ ->
      assert_equal ~printer:string_of_bool false
        (Enemy.sees pillar ~from:(point 1.5 3.5) (point 4.5 3.5)) );
    ( "wall between, looking the other way" >:: fun _ ->
      assert_equal ~printer:string_of_bool false
        (Enemy.sees pillar ~from:(point 4.5 3.5) (point 1.5 3.5)) );
    ( "down an open corridor" >:: fun _ ->
      assert_equal ~printer:string_of_bool true
        (Enemy.sees pillar ~from:(point 1.5 1.5) (point 7.5 1.5)) );
    ( "diagonal across open floor" >:: fun _ ->
      assert_equal ~printer:string_of_bool true
        (Enemy.sees pillar ~from:(point 1.5 1.5) (point 7.5 4.5)) );
    ( "diagonal through the wall" >:: fun _ ->
      assert_equal ~printer:string_of_bool false
        (Enemy.sees pillar ~from:(point 2.5 2.5) (point 4.5 4.5)) );
  ]

let () = run_test_tt_main ("combat" >::: hitscan_tests @ sees_tests)
