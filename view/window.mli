(** The only module that touches the graphics and audio library. *)

type color = { r : int; g : int; b : int }

val width : int
val height : int

val init : title:string -> unit
(** Opens the window and the audio device. If the audio device can't be opened,
    the game still runs, silently. *)

val close : unit -> unit

type sound
(** A sound effect, which may be silent. *)

val load_sound : string -> sound
(** [load_sound path] is the WAV file at [path], or a silent sound if the audio
    device did not open or the file can't be read. Only call after {!init}. *)

val play_sound : sound -> unit
(** [play_sound s] plays [s] once from the start. A silent sound does nothing.
*)

val should_close : unit -> bool
val poll_input : unit -> Smf_core.Input.t

val enter_pressed : unit -> bool
(** Whether Enter was pressed this frame, to leave a status screen. Kept out of
    {!Smf_core.Input.t} because [Game.step] ignores input once a level is over.
*)

val frame_time : unit -> float
(** Seconds taken by the previous frame. *)

val time : unit -> float
(** Seconds since {!init}, for animations that run on their own, like the exit
    portal. *)

val draw_frame : (unit -> unit) -> unit
(** [draw_frame f] clears the screen, runs the drawing in [f], and shows it. *)

val fill_rect : x:int -> y:int -> w:int -> h:int -> color -> unit
(** (x, y) is the top left. Only call inside [draw_frame]. *)

val draw_text : x:int -> y:int -> size:int -> string -> color -> unit
(** [draw_text ~x ~y ~size s c] draws [s] in raylib's default font, [size]
    pixels tall, with (x, y) at its top left. Only call inside [draw_frame]. *)

val text_width : size:int -> string -> int
(** [text_width ~size s] is how many pixels wide [draw_text] draws [s]. *)

val overlay : alpha:int -> color -> unit
(** [overlay ~alpha c] covers the whole screen in [c], [alpha] (0 to 255)
    opaque, over everything drawn so far. Only call inside [draw_frame]. *)
