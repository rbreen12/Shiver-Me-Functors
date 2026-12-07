open OUnit2
open Smf_core

let at kind = Enemy.make kind ~pos:{ x = 2.5; y = 1.5 }

let tests =
  [
    ( "make keeps kind and position" >:: fun _ ->
      let e = at Enemy.Deckhand in
      assert_equal Enemy.Deckhand (Enemy.kind e);
      assert_equal { Vec.x = 2.5; y = 1.5 } (Enemy.pos e) );
    ( "every kind starts alive" >:: fun _ ->
      List.iter
        (fun k ->
          let e = at k in
          assert_bool "positive health" (Enemy.health e > 0);
          assert_bool "alive" (not (Enemy.is_dead e)))
        [ Enemy.Deckhand; Enemy.Musketeer ] );
    ( "damage lowers health" >:: fun _ ->
      let e = at Enemy.Musketeer in
      assert_equal
        (Enemy.health e - 1)
        (Enemy.health (Enemy.damage 1 e))
        ~printer:string_of_int );
    ( "health stops at 0" >:: fun _ ->
      let e = Enemy.damage 1_000_000 (at Enemy.Deckhand) in
      assert_equal 0 (Enemy.health e) ~printer:string_of_int;
      assert_bool "dead" (Enemy.is_dead e) );
  ]

let () = run_test_tt_main ("enemy" >::: tests)
