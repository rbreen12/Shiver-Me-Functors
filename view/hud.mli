(** The HUD drawn over the 3D view: health, ammo, and the current weapon along
    the bottom, a red flash around the edges when the player is hurt, and a
    green "+N" when health or ammo goes up. *)

type t
(** What the HUD remembers between frames: the last health and ammo it saw, how
    much longer to flash, and any recent gain to show. *)

val init : health:int -> ammo:int option -> t
(** [init ~health ~ammo] is a HUD for a player with [health] and [ammo] (as
    {!Smf_core.Weapon.ammo} gives it), not flashing and showing no gains. *)

val step : health:int -> ammo:int option -> dt:float -> t -> t
(** [step ~health ~ammo ~dt hud] is [hud] after [dt] seconds. It starts a flash
    if [health] is lower than the health [hud] last saw, and shows "+N" for a
    second if [health] or [ammo] went up by N. Switching to or from a weapon
    without ammo never counts as a gain. *)

(** One thing to draw, in screen pixels with (x, y) at its top left. *)
type element =
  | Text of {
      x : int;
      y : int;
      size : int;
      text : string;
      color : Window.color;
    }
  | Rect of { x : int; y : int; w : int; h : int; color : Window.color }

val elements :
  t -> health:int -> max_health:int -> Smf_core.Weapon.t -> element list
(** [elements hud ~health ~max_health w] is everything the HUD draws, back to
    front. Health is shown in red at a quarter of [max_health] or less, and a
    recent gain as "+N" in green next to health or ammo. Every element stays
    along the bottom or the edges of the screen, never over its center. *)

val draw : t -> health:int -> max_health:int -> Smf_core.Weapon.t -> unit
(** Draws [elements]. Only call inside {!Window.draw_frame}, after the 3D view.
*)
