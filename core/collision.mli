(** Moving a square hitbox through a level without entering walls. Shared by
    {!Player} and {!Enemy}. *)

val collides : Level.t -> radius:float -> Vec.t -> bool
(** [collides lvl ~radius c] is whether a square hitbox of half-width [radius]
    centered at [c] overlaps a wall. Requires: [radius < 0.5]. *)

val slide : Level.t -> radius:float -> Vec.t -> float * float -> Vec.t
(** [slide lvl ~radius c (dx, dy)] is the center of a hitbox of half-width
    [radius] that started at [c] and moved by ([dx], [dy]). It resolves x and y
    separately, so it slides along walls instead of sticking, and splits long
    moves into short steps, so it never passes through a wall. Requires:
    [radius < 0.5], and [collides lvl ~radius c] is false. *)
