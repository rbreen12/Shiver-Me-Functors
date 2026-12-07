open OUnit2
open Smf_core
open Smf_view

let parse text =
  match Level.parse text with
  | Ok l -> l
  | Error e -> failwith (Level.error_to_string e)

(** A deckhand six cells straight ahead of the player. *)
let hall = parse "#########\n#>.....D#\n#......X#\n#########"

(** A deckhand right next to the player. *)
let next_to_deckhand = parse "#####\n#>D.#\n#..X#\n#####"

(** The player surrounded by deckhands. *)
let surrounded = parse "#####\n#DDD#\n#D>D#\n#DDX#\n#####"

let ammo_ahead = parse "######\n#>a.X#\n######"
let health_ahead = parse "######\n#>+.X#\n######"
let exit_ahead = parse "#####\n#>.X#\n#####"
let forward = { Input.none with forward = true }
let fire = { Input.none with fire = true }
let swing = { Input.none with cutlass = true; fire = true }

let cue_printer cues =
  let name = function
    | Sfx.Gunshot -> "Gunshot"
    | Swing -> "Swing"
    | Health_pickup -> "Health_pickup"
    | Ammo_pickup -> "Ammo_pickup"
    | Hurt -> "Hurt"
    | Victory -> "Victory"
    | Death -> "Death"
  in
  "[" ^ String.concat "; " (List.map name cues) ^ "]"

(** [one_step ?last_level input g] is the cues for one 0.01 s step of [g]. *)
let one_step ?(last_level = true) input g =
  Sfx.cues ~before:g ~after:(Game.step input ~dt:0.01 g) ~last_level

(** [run ?last_level input g] is every cue from stepping [g] 0.05 s at a time
    holding [input], until it is no longer [Playing] or 20 seconds pass. *)
let run ?(last_level = true) input g =
  let rec go g n acc =
    if Game.status g <> Playing || n = 0 then List.rev acc
    else
      let g' = Game.step input ~dt:0.05 g in
      go g' (n - 1)
        (List.rev_append (Sfx.cues ~before:g ~after:g' ~last_level) acc)
  in
  go g 400 []

let count c cues = List.length (List.filter (( = ) c) cues)
let cues_eq = assert_equal ~printer:cue_printer
let int_eq = assert_equal ~printer:string_of_int

let tests =
  [
    ( "an idle step plays nothing" >:: fun _ ->
      cues_eq [] (one_step Input.none (Game.init hall)) );
    ( "firing the pistol plays a gunshot" >:: fun _ ->
      cues_eq [ Gunshot ] (one_step fire (Game.init hall)) );
    ( "a pistol hit is still just a gunshot" >:: fun _ ->
      cues_eq [ Gunshot ] (one_step fire (Game.init next_to_deckhand)) );
    ( "a cutlass miss plays a swing" >:: fun _ ->
      cues_eq [ Swing ] (one_step swing (Game.init hall)) );
    ( "a cutlass hit is still just a swing" >:: fun _ ->
      cues_eq [ Swing ] (one_step swing (Game.init next_to_deckhand)) );
    ( "picking up ammo plays its sound once" >:: fun _ ->
      int_eq 1 (count Sfx.Ammo_pickup (run forward (Game.init ammo_ahead))) );
    ( "picking up health plays its sound once" >:: fun _ ->
      int_eq 1 (count Sfx.Health_pickup (run forward (Game.init health_ahead)))
    );
    ( "taking damage plays the hurt sound" >:: fun _ ->
      let cues = run Input.none (Game.init next_to_deckhand) in
      assert_bool "hurt" (count Sfx.Hurt cues > 0) );
    ( "dying plays the death sound once, not hurt" >:: fun _ ->
      let rec until_dead g =
        let g' = Game.step Input.none ~dt:0.05 g in
        if Game.status g' = Dead then (g, g') else until_dead g'
      in
      let before, after = until_dead (Game.init surrounded) in
      cues_eq [ Death ] (Sfx.cues ~before ~after ~last_level:true) );
    ( "reaching the last exit plays victory once" >:: fun _ ->
      int_eq 1 (count Sfx.Victory (run forward (Game.init exit_ahead))) );
    ( "reaching an earlier level's exit does not" >:: fun _ ->
      int_eq 0
        (count Sfx.Victory
           (run ~last_level:false forward (Game.init exit_ahead))) );
    ( "a frozen game plays nothing" >:: fun _ ->
      let rec until_dead g =
        if Game.status g = Dead then g
        else until_dead (Game.step Input.none ~dt:0.05 g)
      in
      let dead = until_dead (Game.init surrounded) in
      cues_eq [] (one_step fire dead) );
    ( "every sound has its file in sounds/" >:: fun _ ->
      List.iter
        (fun c ->
          let path = Filename.concat ".." (Sfx.file c) in
          assert_bool ("missing " ^ path) (Sys.file_exists path))
        Sfx.all );
  ]

let () = run_test_tt_main ("sfx" >::: tests)
