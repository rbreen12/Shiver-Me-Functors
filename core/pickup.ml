type kind = Health | Ammo
type t = { kind : kind; pos : Vec.t }

(** Health one health pickup restores. *)
let health_restored = 25

(** Shots one ammo pickup adds. *)
let ammo_added = 5

let make kind ~pos = { kind; pos }
let kind pk = pk.kind
let pos pk = pk.pos
let radius = 0.3

let touches (p : Vec.t) pk =
  Float.floor p.x = Float.floor pk.pos.x
  && Float.floor p.y = Float.floor pk.pos.y

let apply pk ~health ~max_health w =
  match pk.kind with
  | Health -> (min max_health (health + health_restored), w)
  | Ammo -> (health, Weapon.add_ammo ammo_added w)
