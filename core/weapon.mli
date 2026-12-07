(** The player's weapon: firing, ammo, and hitscan hit detection. *)

type kind =
  | Cutlass  (** melee: short range, no ammo *)
  | Pistol  (** hitscan: long range, uses ammo *)

type t

val make : kind -> ammo:int -> t
(** [make k ~ammo] is a ready-to-fire weapon of kind [k] holding [ammo] shots.
    [ammo] is ignored for a [Cutlass]. Requires: [ammo >= 0]. *)

val kind : t -> kind

val ammo : t -> int option
(** [None] for a weapon that does not use ammo. *)

val can_fire : t -> bool
(** Whether [fire] would fire now: the weapon has ammo (if it uses any) and has
    finished its cooldown from the last shot. *)

val fire : t -> t
(** [fire w] is [w] just after firing: one less shot, and its cooldown started.
    Requires: [can_fire w]. *)

val add_ammo : int -> t -> t
(** [add_ammo n w] is [w] holding [n] more shots, for ammo pickups. A weapon
    that does not use ammo is unchanged. Requires: [n >= 0]. *)

val step : dt:float -> t -> t
(** [step ~dt w] is [w] after [dt] seconds of cooldown. *)

val recoil : t -> float
(** [recoil w] is how much of [w]'s cooldown is left, from [1.] just after
    firing down to [0.] once it is ready again. For animating the weapon. *)

val damage : t -> int
(** Damage one hit does. *)

val range : t -> float
(** Farthest distance a shot can hit, in cells. *)

val hitscan :
  Level.t -> t -> origin:Vec.t -> angle:float -> Enemy.t list -> int option
(** [hitscan lvl w ~origin ~angle enemies] is the index in [enemies] of the
    nearest enemy hit by a shot fired from [origin] facing [angle], or [None] if
    it misses. An enemy is hit if it is alive, the shot passes within
    {!Enemy.radius} of its position, and it is closer than both [range w] and
    the first wall, found with {!Raycaster.cast}. [Game] then applies
    {!Enemy.damage} to that enemy. *)
