(** The players weapon drawn in first person at the bottom of the screen. The
    gun has a kick and muzzle flash after firing. *)

type rect = { x : int; y : int; w : int; h : int; color : Window.color }
(** One filled rectangle in screen pixels with (x, y) at its top left. *)

val bottom : int
(** The screen row just below the weapon. It sits above the HUD bar. *)

val rects : Smf_core.Weapon.t -> rect list
(** [rects w] is every rectangle that draws [w] back to front. A ready weapon is
    centered on [bottom]. After firing the pistol kicks down and shows a muzzle
    flash and a cutlass swings up and to the left. Both settle back into their
    original position as {!Smf_core.Weapon.recoil} falls to [0.]. Every
    rectangle lies within the screen and above [bottom] plus the kick. *)

val draw : Smf_core.Weapon.t -> unit
(** Draws [rects]. Only call inside [Window.draw_frame] after the 3D view. *)
