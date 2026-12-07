(* Every number that changes how the game plays, so playtesting can tune the
   game from this one file. Numbers that only change how it looks stay with the
   code that draws it. *)

(** How fast the player walks and strafes, in cells per second. *)
let player_speed = 3.0

(** How fast the arrow keys turn the player, in radians per second. *)
let player_turn_speed = Float.pi

(** Half the side length of the player's square hitbox, in cells. Must be less
    than [0.5] so the hitbox overlaps at most a 2 x 2 block of cells, which is
    why checking its four corners is enough. *)
let player_radius = 0.2

(** Radians the view turns per pixel of mouse movement. *)
let mouse_sensitivity = 0.003

(** The player's health at the start of the game. *)
let max_health = 100

(** Shots the pistol holds at the start of the game. *)
let starting_ammo = 12

(** Damage one pistol shot does. *)
let pistol_damage = 25

(** Farthest a pistol shot reaches, in cells. *)
let pistol_range = 20.

(** Seconds between pistol shots. *)
let pistol_cooldown = 0.5

(** Damage one cutlass swing does. *)
let cutlass_damage = 35

(** Farthest a cutlass swing reaches, in cells, measured to the near edge of the
    enemy. *)
let cutlass_range = 1.

(** Seconds between cutlass swings. *)
let cutlass_cooldown = 0.4

(** Half the width of every enemy, in cells: its hitbox, and how close a shot
    must pass to hit it. Must be less than [0.5], like [player_radius]. *)
let enemy_radius = 0.3

(** A deckhand's health when it spawns. *)
let deckhand_health = 50

(** How fast a deckhand charges, in cells per second. Slower than the player, so
    the player can run away. *)
let deckhand_speed = 2.

(** A deckhand hits the player when their centers are this close, in cells. *)
let deckhand_reach = 0.8

(** A deckhand stops charging this close to the player: inside its reach, but
    short of the two hitboxes touching ([player_radius + enemy_radius] apart).
*)
let deckhand_stop = 0.6

(** Damage one deckhand hit does. *)
let deckhand_damage = 10

(** Seconds between deckhand hits. *)
let deckhand_cooldown = 1.

(** A musketeer's health when it spawns. *)
let musketeer_health = 40

(** How fast a musketeer walks, in cells per second. *)
let musketeer_speed = 1.5

(** A musketeer backs away when the player is closer than this, in cells. *)
let musketeer_near = 3.

(** A musketeer walks toward the player when it is farther than this, in cells.
*)
let musketeer_far = 5.

(** Damage one musket shot does. *)
let musketeer_damage = 15

(** Seconds a musketeer takes to reload between shots. *)
let musketeer_reload = 2.

(** Health one health pickup restores. *)
let health_restored = 25

(** Shots one ammo pickup adds. *)
let ammo_added = 5
