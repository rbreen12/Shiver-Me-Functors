open OUnit2
open Smf_core

(** Row 1 is open from x = 1 to x = 6. Row 2 has a stone pillar at column 3,
    between (1.5, 2.5) and (4.5, 2.5). *)
let room =
  match Level.parse "#######\n#.....#\n#..#..#\n#>...X#\n#######\n" with
  | Ok l -> l
  | Error e -> failwith (Level.error_to_string e)

let at kind = Enemy.make kind ~pos:{ x = 2.5; y = 1.5 }
let deckhand x y = Enemy.make Enemy.Deckhand ~pos:{ x; y }
let player : Vec.t = { x = 1.5; y = 1.5 }

let distance (e : Enemy.t) =
  let p = Enemy.pos e in
  Float.hypot (p.x -. player.x) (p.y -. player.y)

let frame_printer = function
  | Enemy.Idle -> "Idle"
  | Moving -> "Moving"
  | Attacking -> "Attacking"
  | Hurt -> "Hurt"
  | Dead -> "Dead"

(** [charge_until_hit e] steps [e] toward [player] 0.05 s at a time until it
    hits, and is the enemy just after that hit. Fails if it never hits within 10
    seconds. *)
let charge_until_hit e =
  let rec go e n =
    if n = 0 then assert_failure "never hit the player"
    else
      match Enemy.step room ~player ~dt:0.05 e with
      | e, 0 -> go e (n - 1)
      | e, _ -> e
  in
  go e 200

let basic_tests =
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

let deckhand_tests =
  [
    ( "moves closer and does not hit from far away" >:: fun _ ->
      let e = deckhand 5.5 1.5 in
      let e', dmg = Enemy.step room ~player ~dt:0.1 e in
      assert_bool "closer" (distance e' < distance e);
      assert_equal 0 dmg ~printer:string_of_int );
    ( "charges until it hits, then hits from close by" >:: fun _ ->
      let e = charge_until_hit (deckhand 5.5 1.5) in
      assert_bool "within a cell" (distance e < 1.) );
    ( "waits for its cooldown between hits" >:: fun _ ->
      let e = charge_until_hit (deckhand 5.5 1.5) in
      let e, dmg = Enemy.step room ~player ~dt:0.01 e in
      assert_equal 0 dmg ~printer:string_of_int;
      let _, dmg = Enemy.step room ~player ~dt:10. e in
      assert_bool "hits again" (dmg > 0) );
    ( "never ends inside a wall" >:: fun _ ->
      let player : Vec.t = { x = 1.5; y = 2.5 } in
      let rec go e n =
        if n > 0 then (
          assert_bool "inside a wall"
            (not (Collision.collides room ~radius:Enemy.radius (Enemy.pos e)));
          go (fst (Enemy.step room ~player ~dt:0.05 e)) (n - 1))
      in
      go (deckhand 4.5 2.5) 200;
      let rec big e n =
        if n > 0 then (
          assert_bool "inside a wall after a long frame"
            (not (Collision.collides room ~radius:Enemy.radius (Enemy.pos e)));
          big (fst (Enemy.step room ~player ~dt:1. e)) (n - 1))
      in
      big (deckhand 4.5 2.5) 20 );
    ( "dead deckhand stays put and never hits" >:: fun _ ->
      let e = Enemy.damage 1_000_000 (deckhand 2.1 1.5) in
      let e', dmg = Enemy.step room ~player ~dt:1. e in
      assert_equal (Enemy.pos e) (Enemy.pos e');
      assert_equal 0 dmg ~printer:string_of_int );
    ( "zero dt changes nothing" >:: fun _ ->
      let e = deckhand 5.5 1.5 in
      let e', dmg = Enemy.step room ~player ~dt:0. e in
      assert_equal (Enemy.pos e) (Enemy.pos e');
      assert_equal 0 dmg ~printer:string_of_int );
  ]

let frame name expected e =
  name >:: fun _ -> assert_equal expected (Enemy.frame e) ~printer:frame_printer

let frame_tests =
  [
    frame "a new enemy is idle" Enemy.Idle (deckhand 5.5 1.5);
    frame "a charging deckhand is moving" Enemy.Moving
      (fst (Enemy.step room ~player ~dt:0.1 (deckhand 5.5 1.5)));
    frame "a deckhand that just hit is attacking" Enemy.Attacking
      (charge_until_hit (deckhand 5.5 1.5));
    frame "a damaged enemy is hurt" Enemy.Hurt
      (Enemy.damage 1 (deckhand 5.5 1.5));
    ( "hurt wears off" >:: fun _ ->
      let e = Enemy.damage 1 (deckhand 5.5 1.5) in
      let e, _ = Enemy.step room ~player ~dt:10. e in
      assert_bool "no longer hurt" (Enemy.frame e <> Enemy.Hurt) );
    frame "a killed enemy is dead" Enemy.Dead
      (Enemy.damage 1_000_000 (deckhand 5.5 1.5));
  ]

(** Row 1 is open from x = 1 to x = 11. Row 2 has a stone pillar at column 5, so
    the line from (1.5, 2.5) to (8.5, 2.5) is blocked. *)
let hall =
  match
    Level.parse
      "############\n#..........#\n#....#.....#\n#>........X#\n############\n"
  with
  | Ok l -> l
  | Error e -> failwith (Level.error_to_string e)

let musketeer x y = Enemy.make Enemy.Musketeer ~pos:{ x; y }

let sees name expected (fx, fy) (tx, ty) =
  name >:: fun _ ->
  assert_equal expected
    (Enemy.sees hall ~from:{ x = fx; y = fy } { x = tx; y = ty })
    ~printer:string_of_bool

let sees_tests =
  [
    sees "down an open row" true (1.5, 1.5) (10.5, 1.5);
    sees "wall between" false (1.5, 2.5) (8.5, 2.5);
    sees "wall between, looking the other way" false (8.5, 2.5) (1.5, 2.5);
    sees "diagonal across open floor" true (1.5, 3.5) (4.5, 1.5);
    sees "diagonal through the pillar" false (4.5, 1.5) (6.5, 3.5);
    sees "a point sees itself" true (3.5, 1.5) (3.5, 1.5);
  ]

(** [run e n] is [e] after [n] steps of 0.05 s in [hall], paired with the total
    damage it dealt to [player]. *)
let run ?(player = player) e n =
  let rec go (e, total) n =
    if n = 0 then (e, total)
    else
      let e, dmg = Enemy.step hall ~player ~dt:0.05 e in
      go (e, total + dmg) (n - 1)
  in
  go (e, 0) n

let musketeer_tests =
  [
    ( "fires with a clear line" >:: fun _ ->
      let _, dmg = Enemy.step hall ~player ~dt:0.05 (musketeer 5.5 1.5) in
      assert_bool "hit" (dmg > 0) );
    ( "does not fire through a wall" >:: fun _ ->
      let player : Vec.t = { x = 1.5; y = 2.5 } in
      let _, total = run ~player (musketeer 8.5 2.5) 10 in
      assert_equal 0 total ~printer:string_of_int );
    ( "waits for its reload" >:: fun _ ->
      let e, _ = Enemy.step hall ~player ~dt:0.05 (musketeer 5.5 1.5) in
      let e, dmg = Enemy.step hall ~player ~dt:0.01 e in
      assert_equal 0 dmg ~printer:string_of_int;
      let _, dmg = Enemy.step hall ~player ~dt:10. e in
      assert_bool "fires again" (dmg > 0) );
    ( "backs away when too close" >:: fun _ ->
      let e = musketeer 2.5 1.5 in
      let e' = fst (Enemy.step hall ~player ~dt:0.1 e) in
      assert_bool "farther" (distance e' > distance e) );
    ( "walks closer when too far" >:: fun _ ->
      let e = musketeer 10.5 1.5 in
      let e' = fst (Enemy.step hall ~player ~dt:0.1 e) in
      assert_bool "closer" (distance e' < distance e) );
    ( "settles at its range and holds it" >:: fun _ ->
      List.iter
        (fun start ->
          let e, _ = run start 400 in
          let e', _ = Enemy.step hall ~player ~dt:0.05 e in
          assert_equal (Enemy.pos e) (Enemy.pos e');
          assert_bool "between the starts" (distance e > 1. && distance e < 9.))
        [ musketeer 2.5 1.5; musketeer 10.5 1.5 ] );
    ( "never backs into a wall" >:: fun _ ->
      let player : Vec.t = { x = 3.5; y = 1.5 } in
      let rec go e n =
        if n > 0 then (
          assert_bool "inside a wall"
            (not (Collision.collides hall ~radius:Enemy.radius (Enemy.pos e)));
          go (fst (Enemy.step hall ~player ~dt:0.05 e)) (n - 1))
      in
      go (musketeer 2.5 1.5) 100 );
  ]

let () =
  run_test_tt_main
    ("enemy"
    >::: basic_tests @ deckhand_tests @ frame_tests @ sees_tests
         @ musketeer_tests)
