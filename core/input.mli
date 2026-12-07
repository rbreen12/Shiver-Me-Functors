(** What the player is holding this frame. Plain data, no graphics library. *)

type t = {
  forward : bool;
  backward : bool;
  strafe_left : bool;
  strafe_right : bool;
  turn_left : bool;
  turn_right : bool;
  fire : bool;  (** fire the current weapon (Space) *)
  pistol : bool;  (** switch to the pistol (1) *)
  cutlass : bool;  (** switch to the cutlass (2) *)
}

val none : t
(** [none] has nothing held. *)
