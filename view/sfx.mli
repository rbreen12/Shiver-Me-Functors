(** Which sound effects a step of the game plays. Worked out by comparing the
    game before and after the step, the same way the HUD works out its flash, so
    [Game] needs no list of events. *)

type cue =
  | Gunshot  (** the pistol fired *)
  | Swing  (** the cutlass swung, hit or miss *)
  | Health_pickup
  | Ammo_pickup
  | Hurt  (** the player took damage and is still alive *)
  | Victory  (** the player reached the exit of the last level *)
  | Death

val all : cue list
(** Every cue, each once. *)

val file : cue -> string
(** [file c] is the WAV file for [c], relative to the repository root. *)

val cues :
  before:Smf_core.Game.t -> after:Smf_core.Game.t -> last_level:bool -> cue list
(** [cues ~before ~after ~last_level] is every sound to play for the step that
    took [before] to [after], where [last_level] is whether this is the last
    level. A step that changed nothing plays nothing. *)
