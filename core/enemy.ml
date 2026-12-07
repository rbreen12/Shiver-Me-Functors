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

(** [charge lvl ~player ~dt e] moves deckhand [e] toward [player], stopping at
    [deckhand_stop], and hits the player if it is within reach and off cooldown.
*)
let charge lvl ~(player : Vec.t) ~dt e =
  let dist = distance e.pos player in
  let len = Float.min (deckhand_speed *. dt) (dist -. deckhand_stop) in
  let pos =
    if len <= 0. then e.pos
    else
      let ux = (player.x -. e.pos.x) /. dist
      and uy = (player.y -. e.pos.y) /. dist in
      Collision.slide lvl ~radius e.pos (ux *. len, uy *. len)
  in
  let e = { e with pos; moving = pos <> e.pos } in
  if distance pos player <= deckhand_reach && e.cooldown <= 0. then
    ( { e with cooldown = deckhand_cooldown; attacking = attack_time },
      deckhand_damage )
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
    | Musketeer -> failwith "TODO"

let sees _ ~from:_ _ = failwith "TODO"

let frame e =
  if is_dead e then Dead
  else if e.hurt > 0. then Hurt
  else if e.attacking > 0. then Attacking
  else if e.moving then Moving
  else Idle
