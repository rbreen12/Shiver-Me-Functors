type t = { level : Level.t; player : Player.t }
type status = Playing | Level_complete | Dead

let max_health = 100
let init level = { level; player = Player.spawn level }
let next_level _ _ = failwith "TODO"
let level g = g.level
let player g = g.player
let enemies _ = failwith "TODO"
let pickups _ = failwith "TODO"
let health _ = failwith "TODO"
let weapon _ = failwith "TODO"
let status _ = failwith "TODO"

(* The level never changes, so stepping the game is just stepping the player
   inside it. Enemies and items will be stepped here once they exist. *)
let step input ~dt g =
  { g with player = Player.step g.level input ~dt g.player }
