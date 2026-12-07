type kind = Health | Ammo
type t = { kind : kind; pos : Vec.t }

let make kind ~pos = { kind; pos }
let kind pk = pk.kind
let pos pk = pk.pos
let radius = 0.3

let touches (p : Vec.t) pk =
  Float.floor p.x = Float.floor pk.pos.x
  && Float.floor p.y = Float.floor pk.pos.y

let apply pk ~health ~max_health w =
  match pk.kind with
  | Health -> (min max_health (health + Tuning.health_restored), w)
  | Ammo -> (health, Weapon.add_ammo Tuning.ammo_added w)
