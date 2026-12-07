open OUnit2
open Smf_core
open Smf_view

let pistol = Weapon.make Weapon.Pistol ~ammo:12
let cutlass = Weapon.make Weapon.Cutlass ~ammo:0
let hud = Hud.init ~health:100 ~ammo:(Some 12)
let hurt = Hud.step ~health:80 ~ammo:(Some 12) ~dt:0.016 hud

let texts hud ~health w =
  List.filter_map
    (function
      | Hud.Text { text; color; _ } -> Some (text, color) | Rect _ -> None)
    (Hud.elements hud ~health ~max_health:100 w)

let rects hud ~health w =
  List.filter
    (function Hud.Rect _ -> true | Text _ -> false)
    (Hud.elements hud ~health ~max_health:100 w)

(** [contains s sub] is whether [sub] appears in [s]. *)
let contains s sub =
  let n = String.length sub in
  let rec go i =
    i + n <= String.length s && (String.sub s i n = sub || go (i + 1))
  in
  go 0

let shows name hud ~health w sub =
  name >:: fun _ ->
  assert_bool
    (Printf.sprintf "no text contains %S" sub)
    (List.exists (fun (t, _) -> contains t sub) (texts hud ~health w))

let health_color health =
  List.assoc (Printf.sprintf "Health %d" health) (texts hud ~health pistol)

(** [box e] is the screen rectangle [e] covers as (x, y, w, h). A text is
    assumed to be at most [size] pixels wide per character, which is wider than
    raylib's default font. *)
let box = function
  | Hud.Text { x; y; size; text; _ } -> (x, y, size * String.length text, size)
  | Rect { x; y; w; h; _ } -> (x, y, w, h)

(** [covers_center e] is whether [e] overlaps the middle half of the screen in
    both directions. *)
let covers_center e =
  let x, y, w, h = box e in
  let cx0 = Window.width / 4 and cx1 = 3 * Window.width / 4 in
  let cy0 = Window.height / 4 and cy1 = 3 * Window.height / 4 in
  x < cx1 && x + w > cx0 && y < cy1 && y + h > cy0

let tests =
  [
    shows "shows health" hud ~health:73 pistol "Health 73";
    shows "shows the pistol" hud ~health:100 pistol "Pistol";
    shows "shows pistol ammo" hud ~health:100 pistol "Ammo 12";
    shows "shows the cutlass" hud ~health:100 cutlass "Cutlass";
    ( "no ammo for the cutlass" >:: fun _ ->
      assert_bool "ammo shown"
        (not
           (List.exists
              (fun (t, _) -> contains t "Ammo")
              (texts hud ~health:100 cutlass))) );
    ( "low health is a different color" >:: fun _ ->
      assert_bool "same color" (health_color 10 <> health_color 100) );
    ( "health above a quarter is not a warning" >:: fun _ ->
      assert_equal (health_color 100) (health_color 26) );
    ( "health at a quarter is a warning" >:: fun _ ->
      assert_equal (health_color 10) (health_color 25) );
    ( "no flash at the start" >:: fun _ ->
      assert_equal
        (List.length (rects hud ~health:100 pistol))
        (List.length
           (rects
              (Hud.step ~health:100 ~ammo:(Some 12) ~dt:0.016 hud)
              ~health:100 pistol))
        ~printer:string_of_int );
    ( "flashes when hurt" >:: fun _ ->
      assert_bool "more rectangles"
        (List.length (rects hurt ~health:80 pistol)
        > List.length (rects hud ~health:100 pistol)) );
    ( "flash wears off" >:: fun _ ->
      let later = Hud.step ~health:80 ~ammo:(Some 12) ~dt:10. hurt in
      assert_equal
        (List.length (rects hud ~health:100 pistol))
        (List.length (rects later ~health:80 pistol))
        ~printer:string_of_int );
    ( "healing does not flash" >:: fun _ ->
      let healed =
        Hud.step ~health:90 ~ammo:(Some 12) ~dt:0.016
          (Hud.init ~health:50 ~ammo:(Some 12))
      in
      assert_equal
        (List.length (rects hud ~health:100 pistol))
        (List.length (rects healed ~health:90 pistol))
        ~printer:string_of_int );
    ( "never covers the center" >:: fun _ ->
      List.iter
        (fun (hud, health, w) ->
          List.iter
            (fun e -> assert_bool "covers the center" (not (covers_center e)))
            (Hud.elements hud ~health ~max_health:100 w))
        [
          (hud, 100, pistol);
          (hurt, 80, pistol);
          (hurt, 5, cutlass);
          (hud, 100, Weapon.make Weapon.Pistol ~ammo:99999);
        ] );
  ]

let () = run_test_tt_main ("hud" >::: tests)
