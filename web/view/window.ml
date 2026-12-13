open Js_of_ocaml

type color = { r : int; g : int; b : int }

let width = 640
let height = 480
let by_id id = Dom_html.getElementById_exn id

let canvas =
  match Dom_html.getElementById_coerce "game" Dom_html.CoerceTo.canvas with
  | Some c -> c
  | None -> failwith "no canvas with id game"

let ctx = canvas##getContext Dom_html._2d_

(** Keys held now, by their position on a US keyboard, like ["KeyW"]. *)
let held : (string, unit) Hashtbl.t = Hashtbl.create 16

let left_button = ref false

(* What happened since the last frame, cleared once that frame has seen it. *)
let mouse_x = ref 0.
let right_clicked = ref false
let enter = ref false

let forget_last_frame () =
  mouse_x := 0.;
  right_clicked := false;
  enter := false

let pointer_locked () =
  Js.Opt.test (Js.Unsafe.get Dom_html.document (Js.string "pointerLockElement"))

(* Browsers refuse the lock for about a second after Esc. The game still runs
   on the keyboard then, and the next click asks again. *)
let lock_pointer () =
  ignore
    (Js.Unsafe.fun_call
       (Js.Unsafe.js_expr
          "(function (c) { var p = c.requestPointerLock && \
           c.requestPointerLock(); if (p && p.catch) p.catch(function () {}); \
           })")
       [| Js.Unsafe.inject canvas |])

let set_paused p =
  Frame.paused := p;
  Hashtbl.reset held;
  left_button := false;
  forget_last_frame ();
  (Js.Unsafe.coerce (by_id "menu"))##.hidden := Js.bool (not p)

let pause () =
  if not !Frame.paused then (
    (by_id "start")##.textContent := Js.some (Js.string "Resume");
    set_paused true)

let listen target event handler =
  ignore
    (Dom_html.addEventListener target
       (Dom_html.Event.make event)
       (Dom_html.handler handler) Js._false)

let key_code (e : Dom_html.keyboardEvent Js.t) =
  Js.Optdef.case e##.code (fun () -> "") Js.to_string

let init ~title:_ =
  let document = Dom_html.document in
  listen (by_id "start") "click" (fun _ ->
      set_paused false;
      lock_pointer ();
      Js._true);
  listen document "keydown" (fun (e : Dom_html.keyboardEvent Js.t) ->
      if !Frame.paused then Js._true
      else
        let code = key_code e in
        if code = "Enter" && not (Hashtbl.mem held code) then enter := true;
        Hashtbl.replace held code ();
        (* Stop the arrow keys and Space from scrolling the page. *)
        match code with
        | "ArrowLeft" | "ArrowRight" | "ArrowUp" | "ArrowDown" | "Space" ->
            Js._false
        | _ -> Js._true);
  listen document "keyup" (fun (e : Dom_html.keyboardEvent Js.t) ->
      Hashtbl.remove held (key_code e);
      Js._true);
  listen canvas "mousedown" (fun (e : Dom_html.mouseEvent Js.t) ->
      if not (pointer_locked ()) then lock_pointer ();
      (match e##.button with
      | 0 -> left_button := true
      | 2 -> right_clicked := true
      | _ -> ());
      Js._false);
  listen document "mouseup" (fun (e : Dom_html.mouseEvent Js.t) ->
      if e##.button = 0 then left_button := false;
      Js._true);
  listen document "mousemove" (fun e ->
      if pointer_locked () then
        mouse_x :=
          !mouse_x +. Js.to_float (Js.Unsafe.get e (Js.string "movementX"));
      Js._true);
  listen canvas "contextmenu" (fun _ -> Js._false);
  (* Esc releases the pointer, so losing it is how the player pauses. *)
  listen document "pointerlockchange" (fun _ ->
      if not (pointer_locked ()) then pause ();
      Js._true);
  listen Dom_html.window "blur" (fun _ ->
      pause ();
      Js._true)

let close () = ()
let should_close () = false

type sound = Dom_html.audioElement Js.t

let load_sound path =
  let audio = Dom_html.createAudio Dom_html.document in
  audio##.src := Js.string path;
  audio##.preload := Js.string "auto";
  audio

let play_sound (s : sound) =
  s##.currentTime := Js.float 0.;
  s##play

let poll_input () =
  let down = Hashtbl.mem held in
  {
    Smf_core.Input.forward = down "KeyW";
    backward = down "KeyS";
    strafe_left = down "KeyA";
    strafe_right = down "KeyD";
    turn_left = down "ArrowLeft";
    turn_right = down "ArrowRight";
    fire = down "Space" || !left_button;
    pistol = down "Digit1";
    cutlass = down "Digit2";
    swap = !right_clicked;
    look = !mouse_x *. Smf_core.Tuning.mouse_sensitivity;
  }

let enter_pressed () = !enter
let now () = Js.to_float (new%js Js.date_now)##getTime /. 1000.
let started = now ()
let time () = now () -. started
let last_frame_time = ref 0.
let frame_time () = !last_frame_time

let css { r; g; b } alpha =
  Js.string (Printf.sprintf "rgba(%d,%d,%d,%.3f)" r g b alpha)

(* A frame draws over 600 rectangles in a few dozen colors, so building the CSS
   text for each one again is wasted work. *)
let opaque : (color, Js.js_string Js.t) Hashtbl.t = Hashtbl.create 256

let set_color c =
  let s =
    match Hashtbl.find_opt opaque c with
    | Some s -> s
    | None ->
        let s = css c 1. in
        Hashtbl.add opaque c s;
        s
  in
  ctx##.fillStyle := s

let rect x y w h =
  let f n = Js.float (float_of_int n) in
  ctx##fillRect (f x) (f y) (f w) (f h)

let fill_rect ~x ~y ~w ~h c =
  set_color c;
  rect x y w h

let draw_frame f =
  fill_rect ~x:0 ~y:0 ~w:width ~h:height { r = 0; g = 0; b = 0 };
  f ();
  forget_last_frame ();
  last_frame_time := Frame.next ()

let set_font size =
  ctx##.font := Js.string (Printf.sprintf "bold %dpx monospace" size)

let draw_text ~x ~y ~size s c =
  set_font size;
  ctx##.textBaseline := Js.string "top";
  set_color c;
  ctx##fillText (Js.string s)
    (Js.float (float_of_int x))
    (Js.float (float_of_int y))

let text_width ~size s =
  set_font size;
  int_of_float (Js.to_float (ctx##measureText (Js.string s))##.width)

let overlay ~alpha c =
  ctx##.fillStyle := css c (float_of_int alpha /. 255.);
  rect 0 0 width height
