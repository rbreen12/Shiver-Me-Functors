(** Draws a game state using [Window]. *)

type strip = { top : int; height : int; color : Window.color }
(** One column's wall strip, covering screen rows [top] through
    [top + height - 1]. *)

val strip : Smf_core.Raycaster.hit -> screen_height:int -> strip
(** [strip hit ~screen_height] is the wall strip for a column that shows [hit].
    Its height is proportional to [1 /. hit.distance], clamped so the strip
    stays on screen, and it is centered vertically. Its color depends on the
    wall type, is darker for [Horizontal] sides than [Vertical] ones, and gets
    darker with distance. Requires: [hit.distance >= 0.] and
    [screen_height >= 0]. *)

type sprite = {
  pos : Smf_core.Vec.t;
  radius : float;
  world_height : float;
  art : Sprite_art.t;
  frame : Smf_core.Enemy.frame;
}
(** Something to draw as a "billboard" like retro shooters. It will always be a
    flat picture that always faces the player. It is {!Smf_core.Enemy.radius}
    cells wide on each side of [pos] and {!sprite_height} cells tall, standing
    on the floor. *)

val enemy_height : float
(** Height of every enemy sprite in cells. *)

val pickup_height : float
(** Height of every pickup sprite in cells. *)

val enemy_sprite : Smf_core.Enemy.t -> sprite
(** [enemy_sprite e] is how [e] is drawn. This includes the position, the art
    given what it is, and its current frame. *)

val pickup_sprite : Smf_core.Pickup.t -> sprite
(** [pickup_sprite pk] is how [pk] is drawn. A crate on the floor at its
    position with art for its kind *)

val portal_height : float
(** Height of the exit portal in cells. *)

val exit_pos : Smf_core.Level.t -> Smf_core.Vec.t
(** [exit_pos lvl] is the center of the exit cell of [lvl]. *)

val exit_sprite : Smf_core.Level.t -> time:float -> sprite
(** [exit_sprite lvl ~time] is the portal standing in the exit cell of [lvl],
    spun to where it is [time] seconds into the game. *)

val game_sprites : Smf_core.Game.t -> sprite list
(** Every enemy (dead ones too as corpses) and every uncollected pickup in the
    game *)

val sprite_strips :
  Smf_core.Player.t ->
  Smf_core.Raycaster.hit array ->
  screen_height:int ->
  sprite list ->
  (int * strip) list
(** [sprite_strips player hits ~screen_height sprites] is every colored strip
    needed to draw the sprites, each paired with its screen column. [hits] is
    {!Smf_core.Raycaster.cast_screen} for [player] with one hit per column.
    Strips come farthest sprite first, so drawing them in order puts neareast
    sprite on top in the view. Only columns where a sprite is in front of the
    wall are included, every strip lies within the screen, and spirtes behind
    the player are left out. Sprites are shaded by distance like walls. *)

val draw : Smf_core.Game.t -> unit
(** Draws ceiling, floor, walls, then {!game_sprites} and the exit portal
    ({!exit_sprite} at [Window.time ()]), then the weapon on top. Only call
    inside [Window.draw_frame]. *)

val draw_with_sprites : Smf_core.Game.t -> sprite list -> unit
(** Draws ceiling, floor, walls, then {!game_sprites}, then the player's weapon
    in first person on top. Only call inside [Window.draw_frame]. *)
