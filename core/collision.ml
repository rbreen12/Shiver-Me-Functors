(** Longest distance moved in one substep. Much shorter than a wall cell, so a
    substep can never carry the hitbox through one. *)
let max_substep = 0.1

(** Gap kept between the hitbox and a wall it is pushed against, so the floating
    point result never lands exactly on the wall's edge. *)
let epsilon = 1e-6

(* [radius < 0.5] means the hitbox overlaps at most a 2 x 2 block of cells,
   which is why checking its four corners is enough. *)
let collides lvl ~radius (c : Vec.t) =
  List.exists
    (fun (dx, dy) -> Level.is_solid lvl { x = c.x +. dx; y = c.y +. dy })
    [
      (-.radius, -.radius);
      (radius, -.radius);
      (-.radius, radius);
      (radius, radius);
    ]

(** [axis d] is [1.] when [d] is positive or zero and [-1.] when negative, so
    the clamp below knows which side of the wall the hitbox approached from. *)
let axis d = if d < 0. then -1. else 1.

(** [clamp_to_wall ~radius c d] is the center coordinate that leaves the hitbox
    just short of the grid line it crossed while moving [d] to reach [c]. *)
let clamp_to_wall ~radius c d =
  if axis d > 0. then Float.floor (c +. radius) -. radius -. epsilon
  else Float.ceil (c -. radius) +. radius +. epsilon

(** [move_axis lvl ~radius p d ~get ~set] moves [p] by [d] along one axis, where
    [set p v] is [p] with that axis's coordinate replaced by [v] and [get] reads
    it. If the move would overlap a wall, the hitbox stops against the wall
    instead. Requires: [p] does not collide and [|d| <= max_substep]. *)
let move_axis lvl ~radius (p : Vec.t) d ~get ~set =
  if d = 0. then p
  else
    let target = set p (get p +. d) in
    if not (collides lvl ~radius target) then target
    else
      let clamped = set p (clamp_to_wall ~radius (get target) d) in
      (* Only accept the clamp if it moved in the direction of travel and is
         clear of walls; otherwise stay put. *)
      let progressed = (get clamped -. get p) *. axis d >= 0. in
      if progressed && not (collides lvl ~radius clamped) then clamped else p

let slide lvl ~radius (p : Vec.t) (dx, dy) =
  let dist = Float.sqrt ((dx *. dx) +. (dy *. dy)) in
  let steps = max 1 (int_of_float (Float.ceil (dist /. max_substep))) in
  let sx = dx /. float_of_int steps and sy = dy /. float_of_int steps in
  let get_x (v : Vec.t) = v.x and set_x (v : Vec.t) x = { v with x } in
  let get_y (v : Vec.t) = v.y and set_y (v : Vec.t) y = { v with y } in
  let rec go p n =
    if n = 0 then p
    else
      let p = move_axis lvl ~radius p sx ~get:get_x ~set:set_x in
      let p = move_axis lvl ~radius p sy ~get:get_y ~set:set_y in
      go p (n - 1)
  in
  go p steps
