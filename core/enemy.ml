type kind = Deckhand | Musketeer
type frame = Idle | Moving | Attacking | Hurt | Dead

type t = {
  kind : kind;
  pos : Vec.t;
  health : int;
  cooldown : float;
  hurt : float;
  attacking : float;
  moving : bool;
}
(** AF: an enemy of kind [kind] standing at [pos] with [health] left. It can
    attack again in [cooldown] seconds, is shown hurt for [hurt] more seconds
    and attacking for [attacking] more seconds, and [moving] is whether its last
    step moved it. RI: [health >= 0]; the three timers are [>= 0.]; [pos] is the
    center of a hitbox of half-width [radius] that overlaps no wall. *)

(** A deckhand's health when it spawns. *)
let deckhand_health = 50

(** A musketeer's health when it spawns. *)
let musketeer_health = 40

(** How fast a deckhand charges, in cells per second. Slower than the player, so
    the player can run away. *)
let deckhand_speed = 2.

(** A deckhand hits the player when their centers are this close, in cells. *)
let deckhand_reach = 0.8

(** A deckhand stops charging this close to the player: inside its reach, but
    short of the two hitboxes touching (0.2 + 0.3 apart). *)
let deckhand_stop = 0.6

(** Damage one deckhand hit does. *)
let deckhand_damage = 10

(** Seconds between deckhand hits. *)
let deckhand_cooldown = 1.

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

(** Seconds an enemy is shown hurt after taking damage. *)
let hurt_time = 0.2

(** Seconds an enemy is shown attacking after it attacks. *)
let attack_time = 0.3

let radius = 0.3

let make kind ~pos =
  {
    kind;
    pos;
    health =
      (match kind with
      | Deckhand -> deckhand_health
      | Musketeer -> musketeer_health);
    cooldown = 0.;
    hurt = 0.;
    attacking = 0.;
    moving = false;
  }

let kind e = e.kind
let pos e = e.pos
let health e = e.health
let is_dead e = e.health = 0

let damage n e =
  {
    e with
    health = max 0 (e.health - n);
    hurt = (if n > 0 then hurt_time else e.hurt);
  }

let distance (a : Vec.t) (b : Vec.t) = Float.hypot (b.x -. a.x) (b.y -. a.y)

(* A ray stops at the first wall it meets, so nothing blocks the line when
   that wall is at least as far away as [p]. *)
let sees lvl ~(from : Vec.t) (p : Vec.t) =
  let dist = distance from p in
  dist = 0.
  || (Raycaster.cast lvl ~origin:from
        ~angle:(atan2 (p.y -. from.y) (p.x -. from.x)))
       .distance >= dist

(** [walk lvl e ~toward len] is [e] after walking [len] cells straight toward
    [toward], or away from it if [len] is negative, sliding along walls. *)
let walk lvl e ~(toward : Vec.t) len =
  let dist = distance e.pos toward in
  let pos =
    if len = 0. || dist = 0. then e.pos
    else
      let ux = (toward.x -. e.pos.x) /. dist
      and uy = (toward.y -. e.pos.y) /. dist in
      Collision.slide lvl ~radius e.pos (ux *. len, uy *. len)
  in
  { e with pos; moving = pos <> e.pos }

(** [attack e ~cooldown ~damage] is [e] just after attacking, paired with the
    damage it dealt. *)
let attack e ~cooldown ~damage =
  ({ e with cooldown; attacking = attack_time }, damage)

(** [charge lvl ~player ~dt e] moves deckhand [e] toward [player], stopping at
    [deckhand_stop], and hits the player if it is within reach and off cooldown.
*)
let charge lvl ~player ~dt e =
  let gap = distance e.pos player -. deckhand_stop in
  let e =
    walk lvl e ~toward:player
      (Float.max 0. (Float.min (deckhand_speed *. dt) gap))
  in
  if distance e.pos player <= deckhand_reach && e.cooldown <= 0. then
    attack e ~cooldown:deckhand_cooldown ~damage:deckhand_damage
  else (e, 0)

(** [keep_distance lvl ~player ~dt e] moves musketeer [e] until the player is
    between [musketeer_near] and [musketeer_far] away, and shoots if it can see
    the player and has reloaded. *)
let keep_distance lvl ~player ~dt e =
  let dist = distance e.pos player in
  let most = musketeer_speed *. dt in
  let len =
    if dist < musketeer_near then -.Float.min most (musketeer_near -. dist)
    else if dist > musketeer_far then Float.min most (dist -. musketeer_far)
    else 0.
  in
  let e = walk lvl e ~toward:player len in
  if e.cooldown <= 0. && sees lvl ~from:e.pos player then
    attack e ~cooldown:musketeer_reload ~damage:musketeer_damage
  else (e, 0)

let step lvl ~player ~dt e =
  if is_dead e || not (dt > 0.) then (e, 0)
  else
    let tick t = Float.max 0. (t -. dt) in
    let e =
      {
        e with
        cooldown = tick e.cooldown;
        hurt = tick e.hurt;
        attacking = tick e.attacking;
      }
    in
    match e.kind with
    | Deckhand -> charge lvl ~player ~dt e
    | Musketeer -> keep_distance lvl ~player ~dt e

let frame e =
  if is_dead e then Dead
  else if e.hurt > 0. then Hurt
  else if e.attacking > 0. then Attacking
  else if e.moving then Moving
  else Idle
