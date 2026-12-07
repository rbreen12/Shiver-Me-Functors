(* Walk around a test level with hardcoded sprites, to check sprite drawing
   before enemies exist in [Game]. Run from the repo root:
   dune exec demo/sprite_demo.exe *)

open Smf_core
open Smf_view

let sprite kind frame x y =
  {
    Renderer.pos = { Vec.x; y };
    art = Sprite_art.for_kind kind;
    frame;
    radius = Enemy.radius;
    height = Renderer.sprite_height;
  }

let pickup kind x y =
  Renderer.pickup_sprite (Pickup.make kind ~pos:{ Vec.x; y })

let frames = [| Enemy.Idle; Moving; Attacking; Hurt; Dead |]

(** [sprites t] is the sprites to draw [t] seconds after the demo started. *)
let sprites t =
  let cycling = frames.(int_of_float (t /. 0.75) mod Array.length frames) in
  [
    (* Half hidden behind the corner of the pillar. *)
    sprite Enemy.Deckhand Idle 7.2 3.4;
    (* Two overlapping musketeers. *)
    sprite Enemy.Musketeer Idle 9.5 2.0;
    sprite Enemy.Musketeer Idle 10.2 2.3;
    (* Right up against the east wall. *)
    sprite Enemy.Deckhand Idle 12.7 1.5;
    (* Cycles through every frame. *)
    sprite Enemy.Deckhand cycling 2.5 5.3;
    (* One crate of each kind, with a deckhand standing behind the ammo. *)
    pickup Pickup.Health 3.5 1.5;
    pickup Pickup.Ammo 5.5 2.5;
    sprite Enemy.Deckhand Idle 6.5 2.5;
  ]

let rec loop game t =
  if not (Window.should_close ()) then (
    let dt = min 0.05 (Window.frame_time ()) in
    let game = Game.step (Window.poll_input ()) ~dt game in
    Window.draw_frame (fun () ->
        Renderer.draw_with_sprites game
          (Renderer.exit_sprite (Game.level game) :: sprites t));
    loop game (t +. dt))

let () =
  match Level.load "levels/sprite_test.txt" with
  | Error e ->
      prerr_endline (Level.error_to_string e);
      exit 1
  | Ok level ->
      Window.init ~title:"Sprite demo";
      loop (Game.init level) 0.;
      Window.close ()
