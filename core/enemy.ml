type kind = Deckhand | Musketeer

type t = { kind : kind; pos : Vec.t; health : int }
(** AF: an enemy of kind [kind] standing at [pos] with [health] left. RI:
    [health >= 0]. *)

type frame = Idle | Moving | Attacking | Hurt | Dead

(** A deckhand's health when it spawns. *)
let deckhand_health = 50

(** A musketeer's health when it spawns. *)
let musketeer_health = 40

let make kind ~pos =
  {
    kind;
    pos;
    health =
      (match kind with
      | Deckhand -> deckhand_health
      | Musketeer -> musketeer_health);
  }

let kind e = e.kind
let pos e = e.pos
let radius = 0.3
let health e = e.health
let is_dead e = e.health = 0
let damage n e = { e with health = max 0 (e.health - n) }
let step _ ~player:_ ~dt:_ _ = failwith "TODO"
let sees _ ~from:_ _ = failwith "TODO"
let frame _ = failwith "TODO"
