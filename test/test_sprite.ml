open OUnit2
open Smf_core

let pi = Float.pi
let near ?(eps = 1e-6) a b = Float.abs (a -. b) < eps
let float_eq = assert_equal ~printer:string_of_float ~cmp:near
let cols_printer l = "[" ^ String.concat "; " (List.map string_of_int l) ^ "]"
let cols_eq = assert_equal ~printer:cols_printer
let at x y angle = Player.make ~pos:{ x; y } ~angle

(** A 90 degree field of view, so [tan (fov / 2) = 1] and the numbers in the
    tests below are easy to work out by hand. *)
let fov90 = pi /. 2.

let project_exn player ~fov ~columns ~radius p =
  match Sprite.project player ~fov ~columns ~radius p with
  | Some s -> s
  | None -> assert_failure "expected the sprite to be in front of the player"

(** [hits ds] is a fake [Raycaster.cast_screen] result whose column [i] has a
    wall at distance [ds.(i)]. *)
let hits ds =
  Array.map
    (fun distance ->
      {
        Raycaster.distance;
        wall = Level.Stone;
        side = Raycaster.Vertical;
        offset = 0.;
      })
    ds

let open_hits n = hits (Array.make n infinity)
let sprite center width depth = { Sprite.center; width; depth }

(** A 7 x 6 room with a one-cell pillar covering 3 <= x < 4 and 3 <= y < 4. *)
let room =
  match
    Level.parse "#######\n#>....#\n#.....#\n#..#..#\n#....X#\n#######\n"
  with
  | Ok l -> l
  | Error e -> failwith (Level.error_to_string e)

let project_tests =
  [
    ( "straight ahead is centered at the given depth" >:: fun _ ->
      let s =
        project_exn (at 1. 1. 0.) ~fov:fov90 ~columns:640 ~radius:0.5
          { x = 4.; y = 1. }
      in
      float_eq 320. s.center;
      float_eq 3. s.depth );
    ( "width at depth 1 with a 90 degree fov" >:: fun _ ->
      (* radius / (depth * tan 45) * columns = 0.5 * 640 *)
      let s =
        project_exn (at 0. 0. 0.) ~fov:fov90 ~columns:640 ~radius:0.5
          { x = 1.; y = 0. }
      in
      float_eq 320. s.width );
    ( "twice as far is half as wide" >:: fun _ ->
      let p = at 0. 0. 0. in
      let w d =
        (project_exn p ~fov:fov90 ~columns:640 ~radius:0.3 { x = d; y = 0. })
          .width
      in
      float_eq (w 2. /. 2.) (w 4.) );
    ( "behind the player is None" >:: fun _ ->
      assert_equal None
        (Sprite.project (at 5. 5. 0.) ~fov:fov90 ~columns:640 ~radius:0.5
           { x = 3.; y = 5. }) );
    ( "exactly beside the player is None" >:: fun _ ->
      assert_equal None
        (Sprite.project (at 5. 5. 0.) ~fov:fov90 ~columns:640 ~radius:0.5
           { x = 5.; y = 7. }) );
    ( "positive y is to the right when facing +x" >:: fun _ ->
      (* y grows down, so turning toward +y is turning right on screen. *)
      let p = at 0. 0. 0. in
      let s = project_exn p ~fov:fov90 ~columns:640 ~radius:0.5 in
      assert_bool "right of center" ((s { x = 2.; y = 1. }).center > 320.);
      assert_bool "left of center" ((s { x = 2.; y = -1. }).center < 320.) );
    ( "edge of the field of view is the edge of the screen" >:: fun _ ->
      (* At 45 degrees off center with a 90 degree fov. *)
      let s = project_exn (at 0. 0. 0.) ~fov:fov90 ~columns:640 ~radius:0.1 in
      float_eq 640. (s { x = 1.; y = 1. }).center;
      float_eq 0. (s { x = 1.; y = -1. }).center );
    ( "outside the field of view is still projected, off screen" >:: fun _ ->
      let s =
        project_exn (at 0. 0. 0.) ~fov:fov90 ~columns:640 ~radius:0.1
          { x = 1.; y = 3. }
      in
      assert_bool "past the right edge" (s.center > 640.) );
    ( "depth is along the view direction, not straight line" >:: fun _ ->
      let s =
        project_exn (at 0. 0. 0.) ~fov:fov90 ~columns:640 ~radius:0.5
          { x = 2.; y = 1.5 }
      in
      float_eq 2. s.depth );
    ( "rotating the player and the point together changes nothing" >:: fun _ ->
      let a =
        project_exn (at 0. 0. 0.) ~fov:1.2 ~columns:300 ~radius:0.4
          { x = 3.; y = 1. }
      in
      (* Same point rotated a quarter turn about the player: (x, y) -> (-y, x). *)
      let b =
        project_exn
          (at 0. 0. (pi /. 2.))
          ~fov:1.2 ~columns:300 ~radius:0.4 { x = -1.; y = 3. }
      in
      float_eq a.center b.center;
      float_eq a.width b.width;
      float_eq a.depth b.depth );
    ( "inverse of the raycaster's column to ray mapping" >:: fun _ ->
      (* A point on the ray through the center of column [i], as
         [Raycaster.cast_screen] computes it, projects to [i + 0.5]. *)
      let columns = 200 and fov = 1.1 and angle = 0.7 in
      let player = at 2. 3. angle in
      let half = tan (fov /. 2.) in
      List.iter
        (fun i ->
          let camera_x =
            (2. *. (float_of_int i +. 0.5) /. float_of_int columns) -. 1.
          in
          let ray = angle +. atan (camera_x *. half) in
          let p : Vec.t =
            { x = 2. +. (4. *. cos ray); y = 3. +. (4. *. sin ray) }
          in
          let s = project_exn player ~fov ~columns ~radius:0.5 p in
          float_eq (float_of_int i +. 0.5) s.center)
        [ 0; 1; 57; 100; 150; 199 ] );
  ]

let visible_columns_tests =
  [
    ( "covers columns whose centers are inside the sprite" >:: fun _ ->
      (* Spans [3, 7): centers 3.5, 4.5, 5.5, 6.5. *)
      cols_eq [ 3; 4; 5; 6 ]
        (Sprite.visible_columns (sprite 5. 4. 1.) (open_hits 10)) );
    ( "left edge on a column center includes it, right edge excludes it"
    >:: fun _ ->
      (* Spans [3.5, 5.5): centers 3.5 and 4.5, not 5.5. *)
      cols_eq [ 3; 4 ]
        (Sprite.visible_columns (sprite 4.5 2. 1.) (open_hits 10)) );
    ( "narrower than a column and missing its center is empty" >:: fun _ ->
      cols_eq [] (Sprite.visible_columns (sprite 5.2 0.2 1.) (open_hits 10)) );
    ( "clamped at the left edge of the screen" >:: fun _ ->
      cols_eq [ 0; 1 ] (Sprite.visible_columns (sprite 0. 4. 1.) (open_hits 10))
    );
    ( "clamped at the right edge of the screen" >:: fun _ ->
      cols_eq [ 8; 9 ]
        (Sprite.visible_columns (sprite 10. 4. 1.) (open_hits 10)) );
    ( "wider than the screen covers every column" >:: fun _ ->
      cols_eq [ 0; 1; 2; 3; 4 ]
        (Sprite.visible_columns (sprite 2.5 1000. 0.1) (open_hits 5)) );
    ( "entirely off screen is empty" >:: fun _ ->
      cols_eq [] (Sprite.visible_columns (sprite (-5.) 2. 1.) (open_hits 10));
      cols_eq [] (Sprite.visible_columns (sprite 15. 2. 1.) (open_hits 10)) );
    ( "hidden behind a closer wall" >:: fun _ ->
      cols_eq []
        (Sprite.visible_columns (sprite 5. 4. 3.) (hits (Array.make 10 2.))) );
    ( "at the same depth as the wall is hidden" >:: fun _ ->
      cols_eq []
        (Sprite.visible_columns (sprite 5. 4. 2.) (hits (Array.make 10 2.))) );
    ( "partly hidden keeps only the uncovered columns" >:: fun _ ->
      let walls = [| 5.; 5.; 5.; 1.; 1.; 5.; 5.; 5.; 5.; 5. |] in
      cols_eq [ 2; 5 ] (Sprite.visible_columns (sprite 4. 4. 3.) (hits walls))
    );
    ( "empty screen" >:: fun _ ->
      cols_eq [] (Sprite.visible_columns (sprite 0. 4. 1.) (open_hits 0)) );
  ]

(** End to end with the real raycaster: the player stands at (3.5, 1.5) facing
    down (+y) at the pillar. *)
let raycaster_tests =
  let player = at 3.5 1.5 (pi /. 2.) in
  let fov = 1.0 and columns = 64 in
  let visible p =
    let hs = Raycaster.cast_screen room player ~fov ~columns in
    match Sprite.project player ~fov ~columns ~radius:0.2 p with
    | None -> []
    | Some s -> Sprite.visible_columns s hs
  in
  [
    ( "sprite in front of the pillar is visible" >:: fun _ ->
      assert_bool "some columns visible" (visible { x = 3.5; y = 2.5 } <> []) );
    ( "sprite behind the pillar is hidden" >:: fun _ ->
      cols_eq [] (visible { x = 3.5; y = 4.5 }) );
    ( "sprite behind the player is not drawn" >:: fun _ ->
      cols_eq [] (visible { x = 3.5; y = 1.1 }) );
  ]

let () =
  run_test_tt_main
    ("sprite"
    >::: [
           "project" >::: project_tests;
           "visible_columns" >::: visible_columns_tests;
           "with raycaster" >::: raycaster_tests;
         ])
