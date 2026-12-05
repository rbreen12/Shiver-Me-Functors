(** Every enemy in a level. One abstract type covers every kind, so [Game]
    steps, damages, and draws them all the same way without knowing how each
    kind is represented. *)

type kind =
  | Deckhand  (** charges the player and attacks up close with a cutlass *)
  | Musketeer
      (** keeps its distance and shoots when it has line of sight to the player
      *)

type t
(** One enemy: its kind, position, health, and whatever state its behavior needs
    (for example a musketeer's reload time). *)

val make : kind -> pos:Vec.t -> t
(** [make k ~pos] is a full-health enemy of kind [k] standing at [pos].
    Requires: [pos] is in a floor cell. *)

val kind : t -> kind
val pos : t -> Vec.t

val radius : float
(** Half the width of every enemy, in cells: the size of its hitbox, the
    distance a shot must pass within to hit it, and how wide its sprite is
    drawn. *)

val health : t -> int
(** Never negative. *)

val is_dead : t -> bool
(** [is_dead e] is [health e = 0]. Dead enemies stay in the level as corpses:
    [step] leaves them where they are and they never attack. *)

val damage : int -> t -> t
(** [damage n e] is [e] after taking [n] damage. Health stops at 0. Requires:
    [n >= 0]. *)

val step : Level.t -> player:Vec.t -> dt:float -> t -> t * int
(** [step lvl ~player ~dt e] is [e] after [dt] seconds of following its behavior
    toward a player at [player], paired with the damage it dealt to the player
    during that time (0 if it did not attack). Like {!Player.step}, it never
    ends inside a wall. Line of sight is checked with {!Raycaster.cast}. *)

val sees : Level.t -> from:Vec.t -> Vec.t -> bool
(** [sees lvl ~from p] is whether the straight line from [from] to [p] crosses
    no wall. Musketeers only shoot when this holds; it is exposed so it can be
    tested on its own. *)

(** What the renderer needs to draw an enemy as a sprite. *)
type frame = Idle | Moving | Attacking | Hurt | Dead

val frame : t -> frame
(** The animation state to draw. The renderer picks the image from [kind] and
    [frame], and scales and hides it using [pos] and the wall distances from
    {!Raycaster.cast_screen}. *)
