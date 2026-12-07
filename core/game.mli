(** The whole game state and the pure step function. *)

type t

(** Whether the current level is still being played. *)
type status =
  | Playing
  | Level_complete  (** the player reached the exit *)
  | Dead  (** the player's health reached 0 *)

val max_health : int
(** The player's health at the start of the game. *)

val init : Level.t -> t
(** [init lvl] starts [lvl] with the player at its spawn with [max_health] and a
    pistol, one {!Enemy.t} per enemy spawn and one {!Pickup.t} per pickup in
    {!Level.entities}, and status [Playing]. *)

val next_level : Level.t -> t -> t
(** [next_level lvl g] starts [lvl] like [init], but keeps the player's health
    and weapon (including its ammo) from [g]. *)

val level : t -> Level.t
val player : t -> Player.t

val enemies : t -> Enemy.t list
(** Every enemy in the level, dead ones included, in the order of
    {!Level.entities}. *)

val pickups : t -> Pickup.t list
(** The pickups not yet collected. *)

val health : t -> int
(** Between 0 and [max_health]. *)

val weapon : t -> Weapon.t
val status : t -> status

val step : Input.t -> dt:float -> t -> t
(** [step input ~dt g] is the state [dt] seconds after [g]. Once [status g] is
    not [Playing], it is [g]. *)
