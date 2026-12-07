(** The HUD drawn over the 3D view: health, ammo, and the current weapon along
    the bottom, and a red flash around the edges when the player is hurt. *)

type t
(** What the HUD remembers between frames: the last health it saw, and how much
    longer to flash. *)

val init : health:int -> t
(** [init ~health] is a HUD for a player with [health], not flashing. *)

val step : health:int -> dt:float -> t -> t
(** [step ~health ~dt hud] is [hud] after [dt] seconds. It starts a flash if
    [health] is lower than the health [hud] last saw. *)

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
    front. Health is shown in red at a quarter of [max_health] or less. Every
    element stays along the bottom or the edges of the screen, never over its
    center. *)

val draw : t -> health:int -> max_health:int -> Smf_core.Weapon.t -> unit
(** Draws [elements]. Only call inside {!Window.draw_frame}, after the 3D view.
*)
