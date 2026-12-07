open OUnit2
open Smf_core

(** Row 1 is an open corridor from x = 1 to the east wall at x = 11. Row 3 has a
    stone pillar at column 5, so its west face is the line x = 5. *)
let room =
  match
    Level.parse
      "############\n\
       #>.........#\n\
       #..........#\n\
       #....#.....#\n\
       #.........X#\n\
       ############\n"
  with
  | Ok l -> l
  | Error e -> failwith (Level.error_to_string e)

let pistol ammo = Weapon.make Weapon.Pistol ~ammo
let cutlass = Weapon.make Weapon.Cutlass ~ammo:0
let enemy x y = Enemy.make Enemy.Musketeer ~pos:{ x; y }

let option_printer = function
  | None -> "None"
  | Some n -> "Some " ^ string_of_int n

(** [shoot w x y angle enemies] is the index of the enemy that [w] hits when
    fired from ([x], [y]) facing [angle]. *)
let shoot ?(w = pistol 10) x y angle enemies =
  Weapon.hitscan room w ~origin:{ x; y } ~angle enemies

let hit name expected actual =
  name >:: fun _ -> assert_equal expected actual ~printer:option_printer

let state_tests =
  [
    ( "fire uses one shot" >:: fun _ ->
      assert_equal (Some 2)
        (Weapon.ammo (Weapon.fire (pistol 3)))
        ~printer:option_printer );
    ( "cannot fire during cooldown" >:: fun _ ->
      let w = Weapon.fire (pistol 3) in
      assert_bool "just fired" (not (Weapon.can_fire w));
      assert_bool "a moment later"
        (not (Weapon.can_fire (Weapon.step ~dt:0.001 w))) );
    ( "cooldown counts down" >:: fun _ ->
      assert_bool "ready again"
        (Weapon.can_fire (Weapon.step ~dt:10. (Weapon.fire (pistol 3)))) );
    ( "cannot fire with no ammo" >:: fun _ ->
      assert_bool "empty" (not (Weapon.can_fire (pistol 0)));
      let last = Weapon.step ~dt:10. (Weapon.fire (pistol 1)) in
      assert_bool "after the last shot" (not (Weapon.can_fire last)) );
    ( "cutlass never needs ammo" >:: fun _ ->
      assert_equal None (Weapon.ammo cutlass) ~printer:option_printer;
      let rec swing w n =
        if n > 0 then (
          assert_bool "can swing" (Weapon.can_fire w);
          swing (Weapon.step ~dt:10. (Weapon.fire w)) (n - 1))
      in
      swing cutlass 20 );
    ( "add_ammo adds shots" >:: fun _ ->
      let w = Weapon.add_ammo 4 (pistol 0) in
      assert_equal (Some 4) (Weapon.ammo w) ~printer:option_printer;
      assert_bool "can fire" (Weapon.can_fire w) );
    ( "add_ammo leaves the cutlass alone" >:: fun _ ->
      assert_equal None
        (Weapon.ammo (Weapon.add_ammo 4 cutlass))
        ~printer:option_printer );
  ]

let r = Enemy.radius

let hitscan_tests =
  [
    hit "direct hit" (Some 0) (shoot 1.5 1.5 0. [ enemy 4.5 1.5 ]);
    hit "passes just inside the radius" (Some 0)
      (shoot 1.5 1.5 0. [ enemy 4.5 (1.5 +. r -. 0.05) ]);
    hit "misses by more than the radius" None
      (shoot 1.5 1.5 0. [ enemy 4.5 (1.5 +. r +. 0.05) ]);
    (* The pillar's face is 2.5 cells away; the enemy is 5 cells away. *)
    hit "enemy behind a wall" None (shoot 2.5 3.5 0. [ enemy 7.5 3.5 ]);
    hit "enemy in front of a wall" (Some 0) (shoot 2.5 3.5 0. [ enemy 4.5 3.5 ]);
    hit "nearer of two is hit" (Some 1)
      (shoot 1.5 1.5 0. [ enemy 6.5 1.5; enemy 3.5 1.5 ]);
    hit "dead enemy is ignored" (Some 1)
      (shoot 1.5 1.5 0.
         [ Enemy.damage 1_000_000 (enemy 3.5 1.5); enemy 6.5 1.5 ]);
    hit "only a dead enemy" None
      (shoot 1.5 1.5 0. [ Enemy.damage 1_000_000 (enemy 3.5 1.5) ]);
    hit "enemy behind the shooter" None (shoot 6.5 1.5 0. [ enemy 3.5 1.5 ]);
    hit "shooting down a column" (Some 0)
      (shoot 1.5 1.5 (Float.pi /. 2.) [ enemy 1.5 3.5 ]);
    (* The cutlass reaches [range] to the near edge of the enemy. *)
    hit "cutlass hits within its range" (Some 0)
      (let x = 1.5 +. Weapon.range cutlass +. r -. 0.2 in
       shoot ~w:cutlass 1.5 1.5 0. [ enemy x 1.5 ]);
    hit "cutlass misses beyond its range" None
      (let x = 1.5 +. Weapon.range cutlass +. r +. 0.2 in
       shoot ~w:cutlass 1.5 1.5 0. [ enemy x 1.5 ]);
  ]

let () = run_test_tt_main ("weapon" >::: state_tests @ hitscan_tests)
