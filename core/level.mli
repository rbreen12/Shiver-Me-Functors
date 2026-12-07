(** A parsed, validated level. *)

type wall = Stone | Wood
type tile = Floor | Wall of wall

(** Something placed on a floor cell when the level starts. [Level] only says
    what and where; [Game] turns each into an {!Enemy.t} or a {!Pickup.t}. It
    cannot build them itself, since [Enemy] depends on [Level]. *)
type entity =
  | Deckhand  (** [D] in a level file *)
  | Musketeer  (** [M] *)
  | Health  (** [+] *)
  | Ammo  (** [a] *)

type t
(** Invariant: rectangular, nonempty, every border cell is a wall, and contains
    exactly one spawn and exactly one exit. *)

(** Rows and columns are 0-indexed from the top left. *)
type error =
  | Cannot_read of string
  | Empty
  | Not_rectangular of { row : int; expected : int; actual : int }
  | Unknown_char of { row : int; col : int; char : char }
  | No_spawn
  | Extra_spawn of { row : int; col : int }
  | Not_enclosed of { row : int; col : int }
  | No_exit
  | Extra_exit of { row : int; col : int }

val parse : string -> (t, error) result
(** [parse text] parses the contents of a level file. *)

val load : string -> (t, error) result
(** [load path] reads and parses the file at [path]. *)

val error_to_string : error -> string
val width : t -> int
val height : t -> int

val tile_at : t -> row:int -> col:int -> tile
(** Total: out of bounds is [Wall Stone], so callers never bounds check. *)

val is_solid : t -> Vec.t -> bool
(** [is_solid lvl p] is whether the cell containing [p] is a wall. *)

val spawn_pos : t -> Vec.t
(** Center of the spawn cell. *)

val spawn_angle : t -> float
(** Radians, using the convention in {!Player.angle}. *)

val entities : t -> (entity * Vec.t) list
(** Every enemy spawn and pickup, each at the center of its cell, in reading
    order (top to bottom, then left to right). *)

val exit_pos : t -> Vec.t
(** Center of the exit cell, where the renderer draws the exit. *)

val is_exit : t -> Vec.t -> bool
(** [is_exit lvl p] is whether [p] is inside the exit cell. *)
