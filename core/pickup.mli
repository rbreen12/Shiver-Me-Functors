(** Items lying in a level that the player collects by walking over them. *)

type kind =
  | Health  (** restores some health, up to the maximum *)
  | Ammo  (** adds shots to the player's weapon *)

type t
(** One uncollected pickup: its kind and position. *)

val make : kind -> pos:Vec.t -> t
(** [make k ~pos] is a pickup of kind [k] lying at [pos]. Requires: [pos] is in
    a floor cell. *)

val kind : t -> kind
val pos : t -> Vec.t

val radius : float
(** Half the width of every pickup, in cells: how wide its sprite is drawn. *)

val touches : Vec.t -> t -> bool
(** [touches p pk] is whether a player standing at [p] is in the same map cell
    as [pk], i.e. [floor p.x = floor (pos pk).x] and
    [floor p.y = floor (pos pk).y]. Distance alone does not count: a player
    just across a cell boundary does not collect [pk]. *)

val apply : t -> health:int -> max_health:int -> Weapon.t -> int * Weapon.t
(** [apply pk ~health ~max_health w] is the player's health and weapon after
    collecting [pk]. Health never goes above [max_health]; ammo is added with
    {!Weapon.add_ammo}. [Game] removes [pk] from the level afterward. Requires:
    [0 <= health <= max_health]. *)
