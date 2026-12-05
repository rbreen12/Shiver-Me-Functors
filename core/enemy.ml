type kind = Deckhand | Musketeer
type t = unit
type frame = Idle | Moving | Attacking | Hurt | Dead

let make _ ~pos:_ = failwith "TODO"
let kind _ = failwith "TODO"
let pos _ = failwith "TODO"
let radius = 0.3
let health _ = failwith "TODO"
let is_dead _ = failwith "TODO"
let damage _ _ = failwith "TODO"
let step _ ~player:_ ~dt:_ _ = failwith "TODO"
let sees _ ~from:_ _ = failwith "TODO"
let frame _ = failwith "TODO"
