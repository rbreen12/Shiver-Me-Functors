type color = { r : int; g : int; b : int }

let width = 640
let height = 480

(** Radians the view turns per pixel of mouse movement. *)
let mouse_sensitivity = 0.003

(* Locking the cursor can report one large jump on the first frame, so that
   frame's movement is ignored. *)
let first_poll = ref true

let init ~title =
  Raylib.init_window width height title;
  (* The FPS test ran well over 60 fps, so capping here keeps the game from
     using a whole CPU core for frames nobody sees. *)
  Raylib.set_target_fps 60;
  (* Hides the cursor and keeps it in the window, so mouse movement turns the
     view instead of leaving the window. *)
  Raylib.disable_cursor ();
  Raylib.init_audio_device ()

let close () =
  if Raylib.is_audio_device_ready () then Raylib.close_audio_device ();
  Raylib.close_window ()

type sound = Raylib.Sound.t option

let load_sound path =
  if Raylib.is_audio_device_ready () && Sys.file_exists path then
    let s = Raylib.load_sound path in
    if Raylib.is_sound_valid s then Some s else None
  else None

let play_sound = function Some s -> Raylib.play_sound s | None -> ()
let should_close () = Raylib.window_should_close ()

let poll_input () =
  let down = Raylib.is_key_down in
  let mouse_x = Raylib.Vector2.x (Raylib.get_mouse_delta ()) in
  let look = if !first_poll then 0. else mouse_x *. mouse_sensitivity in
  first_poll := false;
  {
    Smf_core.Input.forward = down Raylib.Key.W;
    backward = down Raylib.Key.S;
    strafe_left = down Raylib.Key.A;
    strafe_right = down Raylib.Key.D;
    turn_left = down Raylib.Key.Left;
    turn_right = down Raylib.Key.Right;
    fire =
      down Raylib.Key.Space
      || Raylib.is_mouse_button_down Raylib.MouseButton.Left;
    pistol = down Raylib.Key.One;
    cutlass = down Raylib.Key.Two;
    swap = Raylib.is_mouse_button_pressed Raylib.MouseButton.Right;
    look;
  }

let enter_pressed () = Raylib.is_key_pressed Raylib.Key.Enter
let frame_time () = Raylib.get_frame_time ()
let time () = Raylib.get_time ()

let draw_frame f =
  Raylib.begin_drawing ();
  Raylib.clear_background Raylib.Color.black;
  f ();
  Raylib.end_drawing ()

let fill_rect ~x ~y ~w ~h c =
  Raylib.draw_rectangle x y w h (Raylib.Color.create c.r c.g c.b 255)

let draw_text ~x ~y ~size s c =
  Raylib.draw_text s x y size (Raylib.Color.create c.r c.g c.b 255)

let text_width ~size s = Raylib.measure_text s size

let overlay ~alpha c =
  Raylib.draw_rectangle 0 0 width height (Raylib.Color.create c.r c.g c.b alpha)
