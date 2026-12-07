(** The only module that touches the graphics library. *)

type color = { r : int; g : int; b : int }

val width : int
val height : int
val init : title:string -> unit
val close : unit -> unit
val should_close : unit -> bool
val poll_input : unit -> Smf_core.Input.t

val restart_pressed : unit -> bool
(** Whether Enter was pressed this frame, to restart a level after dying. Kept
    out of {!Smf_core.Input.t} because [Game.step] ignores input once the player
    is dead. *)

val frame_time : unit -> float
(** Seconds taken by the previous frame. *)

val draw_frame : (unit -> unit) -> unit
(** [draw_frame f] clears the screen, runs the drawing in [f], and shows it. *)

val fill_rect : x:int -> y:int -> w:int -> h:int -> color -> unit
(** (x, y) is the top left. Only call inside [draw_frame]. *)

val draw_text : x:int -> y:int -> size:int -> string -> color -> unit
(** [draw_text ~x ~y ~size s c] draws [s] in raylib's default font, [size]
    pixels tall, with (x, y) at its top left. Only call inside [draw_frame]. *)
