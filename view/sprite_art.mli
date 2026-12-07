(** Pixel art for sprites, written as raw text like level files. *)

type t = string array
(** Rows from top to bottom all of the same length. Each character is a single
    pixel on screen, ['.'] is transparent and does not appear on screen. *)

val deckhand : t
val musketeer : t
val health_crate : t
val ammo_crate : t

val portal : float -> t
(** [portal phase] is the level exit: a glowing oval portal with spiral arms
    that turn as [phase] grows, one full turn per [1.]. Any [phase] works, so
    callers can pass seconds since the game started. Every [portal phase] has
    the same size. *)

val for_kind : Smf_core.Enemy.kind -> t
(** The art drawn for an enemy of a specific kind *)

val for_pickup : Smf_core.Pickup.kind -> t
(** The art drawn for a pickup of a specific kind *)

val color : Smf_core.Enemy.frame -> char -> Window.color option
(** [color frame c] is the color of pixel [c] in animation [frame], or [None] if
    [c] is ['.']. [Hurt] tints every pixel red and [Dead] turns it a dark gray.
    An unknown character is bright magenta so typos in any art are obvious. *)
