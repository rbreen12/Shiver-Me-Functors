open Smf_core
open Smf_view

(** The levels, in the order they are played. *)
let level_files =
  [ "levels/level1.txt"; "levels/level2.txt"; "levels/level3.txt" ]

(** [loop rest game hud] runs [game] until the window closes, the player dies,
    or the exit of the last level is reached. [rest] are the levels still to
    come. *)
let rec loop rest game hud =
  if not (Window.should_close ()) then
    match (Game.status game, rest) with
    | Dead, _ -> print_endline "You died."
    | Level_complete, [] -> print_endline "You escaped the ship!"
    | Level_complete, next :: rest ->
        let game = Game.next_level next game in
        loop rest game hud
    | Playing, _ ->
        let input = Window.poll_input () in
        let dt = min 0.05 (Window.frame_time ()) in
        let game = Game.step input ~dt game in
        let health = Game.health game and weapon = Game.weapon game in
        let hud = Hud.step ~health ~ammo:(Weapon.ammo weapon) ~dt hud in
        Window.draw_frame (fun () ->
            Renderer.draw game;
            Hud.draw hud ~health ~max_health:Game.max_health weapon);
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
