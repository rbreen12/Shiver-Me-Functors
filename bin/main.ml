open Smf_core
open Smf_view

(** The levels, in the order they are played. *)
let level_files =
  [ "levels/level1.txt"; "levels/level2.txt"; "levels/level3.txt" ]

(** [draw_world game hud] draws the 3D view of [game] with [hud] over it. Only
    call inside {!Window.draw_frame}. *)
let draw_world game hud =
  Renderer.draw game;
  Hud.draw hud ~health:(Game.health game) ~max_health:Game.max_health
    (Game.weapon game)

(** [centered ~y ~size text color] draws [text] centered across the screen with
    its top at [y]. *)
let centered ~y ~size text color =
  let x = (Window.width - Window.text_width ~size text) / 2 in
  Window.draw_text ~x ~y ~size text color

(** [fade a c] is [c] blended [a] of the way from the overlay's dark red, so
    text fades in with it. *)
let fade a (c : Window.color) =
  let mix from into = from + int_of_float (a *. float_of_int (into - from)) in
  { Window.r = mix 40 c.r; g = mix 0 c.g; b = mix 0 c.b }

let blood = { Window.r = 200; g = 20; b = 20 }
let bone = { Window.r = 225; g = 215; b = 195 }
let shadow = { Window.r = 0; g = 0; b = 0 }

(** [draw_death game hud t] draws the death screen [t] seconds after dying: the
    last frame stays behind a dark red veil that fades in over a second, under
    "YOU DIED" and an epitaph. *)
let draw_death game hud t =
  let a = Float.min 1. (t /. 1.) in
  let cy = Window.height / 2 in
  Window.draw_frame (fun () ->
      draw_world game hud;
      Window.overlay ~alpha:(int_of_float (a *. 190.)) { r = 40; g = 0; b = 0 };
      let title = "YOU DIED" and size = 64 in
      let x = (Window.width - Window.text_width ~size title) / 2 in
      Window.draw_text ~x:(x + 4) ~y:(cy - 76) ~size title (fade a shadow);
      Window.draw_text ~x ~y:(cy - 80) ~size title (fade a blood);
      let rule = int_of_float (a *. 240.) in
      Window.fill_rect
        ~x:((Window.width - rule) / 2)
        ~y:(cy - 4) ~w:rule ~h:2 (fade a blood);
      centered ~y:(cy + 14) ~size:20 "Davy Jones claims another soul"
        (fade a bone);
      centered ~y:(cy + 110) ~size:16 "Press Esc to quit" (fade (a *. 0.6) bone))

(** [dead game hud t] shows the death screen until the window closes. *)
let rec dead game hud t =
  if not (Window.should_close ()) then (
    draw_death game hud t;
    dead game hud (t +. Window.frame_time ()))

(** [loop rest game hud] runs [game] until the window closes, the player dies,
    or the exit of the last level is reached. [rest] are the levels still to
    come. *)
let rec loop rest game hud =
  if not (Window.should_close ()) then
    match (Game.status game, rest) with
    | Dead, _ -> dead game hud 0.
    | Level_complete, [] -> print_endline "You escaped the ship!"
    | Level_complete, next :: rest ->
        let game = Game.next_level next game in
        loop rest game hud
    | Playing, _ ->
        let dt = min 0.05 (Window.frame_time ()) in
        let game = Game.step (Window.poll_input ()) ~dt game in
        let hud =
          Hud.step ~health:(Game.health game)
            ~ammo:(Weapon.ammo (Game.weapon game))
            ~dt hud
        in
        Window.draw_frame (fun () -> draw_world game hud);
        loop rest game hud

(** [check path] prints [OK] and exits 0 if the level at [path] is valid, or
    prints the problem and exits 1. It never opens a window, so level authors
    and Cram tests can run it anywhere. *)
let check path =
  match Level.load path with
  | Ok _ ->
      print_endline "OK";
      exit 0
  | Error e ->
      print_endline (Level.error_to_string e);
      exit 1

let play () =
  let load path =
    match Level.load path with
    | Ok level -> level
    | Error e ->
        prerr_endline (path ^ ": " ^ Level.error_to_string e);
        exit 1
  in
  match List.map load level_files with
  | [] -> ()
  | first :: rest ->
      let game = Game.init first in
      let hud =
        Hud.init ~health:(Game.health game)
          ~ammo:(Weapon.ammo (Game.weapon game))
      in
      Window.init ~title:"Shiver Me Functors";
      loop rest game hud;
      Window.close ()

let usage = "usage: main.exe [--check <level file>]"

let () =
  match Array.to_list Sys.argv |> List.tl with
  | [] -> play ()
  | [ "--check"; path ] -> check path
  | _ ->
      prerr_endline usage;
      exit 2
