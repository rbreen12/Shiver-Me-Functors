(** Pure sprite projection: where a point in the world lands on the screen and
    which of its columns are in front of the walls. Draws nothing enabling depth
    logic to be tested without a window. Use the same camera as
    {!Raycaster.cast_screen} so a sprite lines up with the wall columns. *)

type t = {
  center : float;
      (** Screen x of the sprite center in columns. Column [i] covers
          [[i, i + 1)]] so a sprite straight ahead on a 640 column screen has
          [center = 320]. Might be off screen. *)
  width : float;
      (** Width on screen in columns. The sprite is [2 * radius] cells wide in
          the world. can be much wider than the screen when a sprite is very
          close. {!visible_columns} clamps it. *)
  depth : float;
      (** Distance in front of the player along the view direction (not straight
          line distance), so it can be directly compared with perpendicular
          [distance] in {!Raycaster.cast_screen}. Always [> 0.]. *)
}

val project :
  Player.t -> fov:float -> columns:int -> radius:float -> Vec.t -> t option
(** [project player ~fov ~columns ~radius p] is where a sprite centered at [p]
    and [radius] cells wide on each side appears on a screen [columns] wide with
    horizontal field of view [fov], or [None] if [p] is not in front of the
    player. Requires: [0. < fov < pi], [columns > 0], [radius > 0.]. *)

val visible_columns : t -> Raycaster.hit array -> int list
(** [visible_columns s hits] is the screen columns, left to right, that [s]
    covers and where it is closer than the wall in that column. [hits] is the
    result of {!Raycaster.cast_screen} for the same player, [fov] and number of
    columns that [s] was projected with. Only columns in
    [[0, Array.length hits)]] are returned.*)
