open Smf_core
open Smf_view

let rec loop game =
  if not (Window.should_close ()) then (
    let input = Window.poll_input () in
    let game = Game.step input ~dt:(min 0.05 (Window.frame_time ())) game in
    Window.draw_frame (fun () -> Renderer.draw game);
    loop game)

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
  match Level.load "levels/level1.txt" with
  | Error e ->
      prerr_endline (Level.error_to_string e);
      exit 1
  | Ok level ->
      Window.init ~title:"Shiver Me Functors";
      loop (Game.init level);
      Window.close ()

let usage = "usage: main.exe [--check <level file>]"

let () =
  match Array.to_list Sys.argv |> List.tl with
  | [] -> play ()
  | [ "--check"; path ] -> check path
  | _ ->
      prerr_endline usage;
      exit 2
