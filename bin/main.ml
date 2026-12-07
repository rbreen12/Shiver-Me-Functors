open Smf_core
open Smf_view

(** The levels, in the order they are played. *)
let level_files =
  [ "levels/level1.txt"; "levels/level2.txt"; "levels/level3.txt" ]

(** [hud_for g] is a fresh HUD for [g]'s health and ammo, so starting or
    restarting a level never shows a flash or a gain. *)
let hud_for g =
  Hud.init ~health:(Game.health g) ~ammo:(Weapon.ammo (Game.weapon g))

(** [play_frame g hud] reads input, steps [g] and [hud] one frame, draws them,
    and is the new state and HUD. *)
let play_frame g hud =
  let input = Window.poll_input () in
  let dt = min 0.05 (Window.frame_time ()) in
  let g' = Game.step input ~dt g in
  let health = Game.health g' and weapon = Game.weapon g' in
  let hud = Hud.step ~health ~ammo:(Weapon.ammo weapon) ~dt hud in
  Window.draw_frame (fun () ->
      Renderer.draw g';
      Hud.draw hud ~health ~max_health:Game.max_health weapon);
  if Game.status g = Playing && Game.status g' = Dead then
    print_endline "You died. Press Enter to restart the level.";
  (g', hud)

(** [loop ~start ~rest g hud] runs the game from [g] until the window closes or
    the last level is complete. [start] is the state the current level began in,
    so Enter restarts from it after dying, and [rest] are the levels still to
    come. *)
let rec loop ~start ~rest g hud =
  if not (Window.should_close ()) then
    match (Game.status g, rest) with
    | Level_complete, [] -> print_endline "You escaped the ship!"
    | Level_complete, next :: rest ->
        print_endline "Level complete!";
        let g = Game.next_level next g in
        loop ~start:g ~rest g (hud_for g)
    | Dead, _ when Window.restart_pressed () ->
        loop ~start ~rest start (hud_for start)
    | (Playing | Dead), _ ->
        let g, hud = play_frame g hud in
        loop ~start ~rest g hud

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

(** [play ()] loads every level before opening the window, so a broken level is
    reported right away instead of partway through the game. *)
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
      Window.init ~title:"Shiver Me Functors";
      let g = Game.init first in
      loop ~start:g ~rest g (hud_for g);
      Window.close ()

let usage = "usage: main.exe [--check <level file>]"

let () =
  match Array.to_list Sys.argv |> List.tl with
  | [] -> play ()
  | [ "--check"; path ] -> check path
  | _ ->
      prerr_endline usage;
      exit 2
