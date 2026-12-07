(** What the player is doing this frame. Plain data, no graphics library. *)

type t = {
  forward : bool;
  backward : bool;
  strafe_left : bool;
  strafe_right : bool;
  turn_left : bool;
  turn_right : bool;
  fire : bool;  (** fire the current weapon (Space or left click) *)
  pistol : bool;  (** switch to the pistol (1) *)
  cutlass : bool;  (** switch to the cutlass (2) *)
  swap : bool;
      (** switch to the other weapon, true only on the frame of a right click *)
  look : float;
      (** radians to turn this frame from moving the mouse, on top of the arrow
          keys; positive turns right *)
}

val none : t
(** [none] has nothing held and no mouse movement. *)
