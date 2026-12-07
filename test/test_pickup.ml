open OUnit2
open Smf_core

(** A pickup lying in the middle of the cell with column 2 and row 1, which
    covers 2 <= x < 3 and 1 <= y < 2. *)
let at kind = Pickup.make kind ~pos:{ x = 2.5; y = 1.5 }

let touches name expected x y =
  name >:: fun _ ->
  assert_equal expected
    (Pickup.touches { x; y } (at Pickup.Health))
    ~printer:string_of_bool

let ammo_printer = function
  | None -> "None"
  | Some n -> "Some " ^ string_of_int n

let pistol ammo = Weapon.make Weapon.Pistol ~ammo

let touch_tests =
  [
    ( "make keeps kind and position" >:: fun _ ->
      let pk = at Pickup.Ammo in
      assert_equal Pickup.Ammo (Pickup.kind pk);
      assert_equal { Vec.x = 2.5; y = 1.5 } (Pickup.pos pk) );
    touches "standing on it" true 2.5 1.5;
    touches "anywhere in the same cell" true 2.05 1.95;
    touches "the cell's own top left edge" true 2. 1.;
    touches "the cell to the right" false 3. 1.5;
    touches "the cell below" false 2.5 2.;
    touches "the cell to the left, close to the edge" false 1.99 1.5;
    touches "far away" false 7.5 4.5;
  ]

let apply_tests =
  [
    ( "health goes up" >:: fun _ ->
      let health, _ =
        Pickup.apply (at Pickup.Health) ~health:10 ~max_health:100 (pistol 3)
      in
      assert_bool "more health" (health > 10) );
    ( "health is capped at the maximum" >:: fun _ ->
      let health, _ =
        Pickup.apply (at Pickup.Health) ~health:99 ~max_health:100 (pistol 3)
      in
      assert_equal 100 health ~printer:string_of_int );
    ( "full health stays full" >:: fun _ ->
      let health, _ =
        Pickup.apply (at Pickup.Health) ~health:100 ~max_health:100 (pistol 3)
      in
      assert_equal 100 health ~printer:string_of_int );
    ( "health leaves the weapon alone" >:: fun _ ->
      let _, w =
        Pickup.apply (at Pickup.Health) ~health:10 ~max_health:100 (pistol 3)
      in
      assert_equal (Some 3) (Weapon.ammo w) ~printer:ammo_printer );
    ( "ammo goes up" >:: fun _ ->
      let _, w =
        Pickup.apply (at Pickup.Ammo) ~health:10 ~max_health:100 (pistol 3)
      in
      match Weapon.ammo w with
      | Some n -> assert_bool "more ammo" (n > 3)
      | None -> assert_failure "a pistol has ammo" );
    ( "ammo leaves health alone" >:: fun _ ->
      let health, _ =
        Pickup.apply (at Pickup.Ammo) ~health:10 ~max_health:100 (pistol 3)
      in
      assert_equal 10 health ~printer:string_of_int );
    ( "ammo does nothing for the cutlass" >:: fun _ ->
      let _, w =
        Pickup.apply (at Pickup.Ammo) ~health:10 ~max_health:100
          (Weapon.make Weapon.Cutlass ~ammo:0)
      in
      assert_equal None (Weapon.ammo w) ~printer:ammo_printer );
  ]

let () = run_test_tt_main ("pickup" >::: touch_tests @ apply_tests)
