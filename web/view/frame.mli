(** Lets the game loop, which never returns, run in a web page, which has to get
    control back after every frame. *)

val paused : bool ref
(** While true, the game is stopped at its last frame. It starts out paused. *)

val next : unit -> float
(** Hands control back to the browser until it is ready for another frame and
    the game is not paused. It is the seconds since the last frame, not counting
    time spent paused. Only call inside {!run}. *)

val run : (unit -> unit) -> unit
(** [run f] starts [f], and returns as soon as [f] first calls {!next}. *)
