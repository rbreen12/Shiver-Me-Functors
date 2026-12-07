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
  pos : Smf_core.Vec.t;  (** where is stands in the world's space *)
  art : Sprite_art.t;
  frame : Smf_core.Enemy.frame;
}
(** Something to draw as a "billboard" like retro shooters. It will always be a
    flat picture that always faces the player. It is {!Smf_core.Enemy.radius}
    cells wide on each side of [pos] and {!sprite_height} cells tall, standing
    on the floor. *)

val sprite_height : float
(** Height of sprites in cells. A wall is 1.0 for reference. *)

val enemy_sprite : Smf_core.Enemy.t -> sprite
(** [enemy_sprite e] is how [e] is drawn. This includes the position, the art
    given what it is, and its current frame. *)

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
(** Draws ceiling, floor, and walls. Only call inside [Window.draw_frame]. *)

val draw_with_sprites : Smf_core.Game.t -> sprite list -> unit
(** [draw_with_sprites game sprites] is {!draw} followed by [sprites] on top of
    the walls. Only call inside [Window.draw_frame]. *)
