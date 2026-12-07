type t = { center : float; width : float; depth : float }

let project player ~fov ~columns ~radius (p : Vec.t) =
  let origin = Player.pos player in
  let a = Player.angle player in
  let dx = p.x -. origin.x in
  let dy = p.y -. origin.y in
  (* Rotate into camera space: [depth] ahead, [right] to the right on the screen. *)
  let depth = (dx *. cos a) +. (dy *. sin a) in
  let right = (dy *. cos a) -. (dx *. sin a) in
  if depth <= 0. then None
  else
    (* Inverse of the col to ray mapping in [Raycaster.cast_screen]. *)
    let half = tan (fov /. 2.) in
    let cols = float_of_int columns in
    let camera_x = right /. depth /. half in
    let center = (camera_x +. 1.) /. 2. *. cols in
    let width = radius /. (depth *. half) *. cols in
    Some { center; width; depth }

let visible_columns s (hits : Raycaster.hit array) =
  let n = Array.length hits in
  (* Column [i] is covered when its center [i + 0.5] is in [left, right). *)
  let clamp x = Float.max 0. (Float.min (float_of_int n) x) in
  let left = s.center -. (s.width /. 2.) in
  let right = s.center +. (s.width /. 2.) in
  let first = int_of_float (Float.ceil (clamp (left -. 0.5))) in
  let last = int_of_float (Float.ceil (clamp (right -. 0.5))) - 1 in
  List.init (max 0 (last - first + 1)) (fun k -> first + k)
  |> List.filter (fun i -> s.depth < hits.(i).distance)
