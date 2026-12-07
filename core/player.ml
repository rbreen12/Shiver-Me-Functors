type t = { pos : Vec.t; angle : float }
(** AF: the player stands at [pos] facing [angle] radians. RI: [angle] is in
    [\[0, 2pi)]. *)

let two_pi = 2. *. Float.pi

(** [normalize a] is [a] wrapped into [\[0, 2pi)]. *)
let normalize a =
  let a = Float.rem a two_pi in
  let a = if a < 0. then a +. two_pi else a in
  (* Adding [two_pi] to a tiny negative number can round up to [two_pi]. *)
  if a >= two_pi then 0. else a

let make ~pos ~angle = { pos; angle = normalize angle }
let spawn lvl = make ~pos:(Level.spawn_pos lvl) ~angle:(Level.spawn_angle lvl)
let pos p = p.pos
let angle p = p.angle

(** [sign a b] is [1.] if only [a] holds, [-1.] if only [b] holds, and [0.] if
    both or neither do, so opposite keys cancel. *)
let sign a b = (if a then 1. else 0.) -. if b then 1. else 0.

let step lvl (input : Input.t) ~dt p =
  if dt <= 0. then p
  else
    (* Turn first, so the move uses the new facing. Turning right increases
       the angle (clockwise on screen, since y grows down). [look] is already
       how far the mouse turned this frame, so it is not scaled by [dt]. *)
    let turn = sign input.turn_right input.turn_left in
    let angle =
      normalize
        (p.angle +. (turn *. Tuning.player_turn_speed *. dt) +. input.look)
    in
    let fwd = sign input.forward input.backward in
    let right = sign input.strafe_right input.strafe_left in
    (* Facing (cos a, sin a); the player's right is (-sin a, cos a). *)
    let mx = (fwd *. cos angle) -. (right *. sin angle) in
    let my = (fwd *. sin angle) +. (right *. cos angle) in
    let len = Float.sqrt ((mx *. mx) +. (my *. my)) in
    if len = 0. then { p with angle }
    else
      (* Normalize so moving diagonally is no faster than moving straight. *)
      let dist = Tuning.player_speed *. dt in
      let delta = (mx /. len *. dist, my /. len *. dist) in
      {
        pos = Collision.slide lvl ~radius:Tuning.player_radius p.pos delta;
        angle;
      }
