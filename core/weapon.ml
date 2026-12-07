type kind = Cutlass | Pistol

type t = { kind : kind; ammo : int; cooldown : float }
(** AF: a weapon of kind [kind] holding [ammo] shots, which can fire again in
    [cooldown] seconds. RI: [ammo >= 0], and [ammo = 0] for a [Cutlass];
    [cooldown >= 0.]. *)

(** Damage one pistol shot does. *)
let pistol_damage = 25

(** Damage one cutlass swing does. *)
let cutlass_damage = 35

(** Farthest a pistol shot reaches, in cells. *)
let pistol_range = 20.

(** Farthest a cutlass swing reaches, in cells, measured to the near edge of the
    enemy. *)
let cutlass_range = 1.

(** Seconds between pistol shots. *)
let pistol_cooldown = 0.5

(** Seconds between cutlass swings. *)
let cutlass_cooldown = 0.4

let make kind ~ammo =
  {
    kind;
    ammo = (match kind with Pistol -> ammo | Cutlass -> 0);
    cooldown = 0.;
  }

let kind w = w.kind
let ammo w = match w.kind with Pistol -> Some w.ammo | Cutlass -> None

let can_fire w =
  w.cooldown <= 0. && match w.kind with Pistol -> w.ammo > 0 | Cutlass -> true

let fire w =
  match w.kind with
  | Pistol -> { w with ammo = w.ammo - 1; cooldown = pistol_cooldown }
  | Cutlass -> { w with cooldown = cutlass_cooldown }

let add_ammo n w =
  match w.kind with Pistol -> { w with ammo = w.ammo + n } | Cutlass -> w

let step ~dt w = { w with cooldown = Float.max 0. (w.cooldown -. dt) }

let recoil w =
  match w.kind with
  | Pistol -> w.cooldown /. pistol_cooldown
  | Cutlass -> w.cooldown /. cutlass_cooldown

let damage w =
  match w.kind with Pistol -> pistol_damage | Cutlass -> cutlass_damage

let range w =
  match w.kind with Pistol -> pistol_range | Cutlass -> cutlass_range

(* Each enemy is a circle of radius [Enemy.radius]. The distance to an enemy is
   how far the shot travels before it first touches that circle, or 0. if the
   shooter is already inside it, so an enemy standing in front of a wall is hit
   even when its center is level with the wall. *)
let hitscan lvl w ~(origin : Vec.t) ~angle enemies =
  let dx = cos angle and dy = sin angle in
  let limit =
    Float.min (range w) (Raycaster.cast lvl ~origin ~angle).distance
  in
  let distance e =
    let p = Enemy.pos e in
    let vx = p.x -. origin.x and vy = p.y -. origin.y in
    let along = (vx *. dx) +. (vy *. dy) in
    let off = Float.abs ((vx *. dy) -. (vy *. dx)) in
    if Enemy.is_dead e || off > Enemy.radius then None
    else
      let half = sqrt ((Enemy.radius *. Enemy.radius) -. (off *. off)) in
      let d = Float.max 0. (along -. half) in
      if along +. half < 0. || d > limit then None else Some d
  in
  let nearest best (i, e) =
    match (distance e, best) with
    | Some d, Some (bd, _) when d >= bd -> best
    | Some d, _ -> Some (d, i)
    | None, _ -> best
  in
  List.fold_left nearest None (List.mapi (fun i e -> (i, e)) enemies)
  |> Option.map snd
