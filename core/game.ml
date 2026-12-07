type status = Playing | Level_complete | Dead

type t = {
  level : Level.t;
  player : Player.t;
  enemies : Enemy.t list;
  pickups : Pickup.t list;
  health : int;
  pistol : Weapon.t;
  cutlass : Weapon.t;
  holding : Weapon.kind;
  status : status;
}
(** AF: the player stands in [level] with [health] left, carrying [pistol] and
    [cutlass] and holding the one of kind [holding]. [enemies] are every enemy
    in the level, dead ones included, and [pickups] are the ones not yet
    collected. RI: [0 <= health <= max_health]; [enemies] stays in the order of
    {!Level.entities}; [pistol] and [cutlass] are of those kinds; [status] is
    [Dead] if [health = 0], otherwise [Level_complete] if the player is in the
    exit cell, otherwise [Playing]. *)

let max_health = 100

(** Shots the pistol holds at the start of the game. *)
let starting_ammo = 12

let init level =
  let enemies, pickups =
    List.fold_right
      (fun (entity, pos) (enemies, pickups) ->
        match (entity : Level.entity) with
        | Deckhand -> (Enemy.make Deckhand ~pos :: enemies, pickups)
        | Musketeer -> (Enemy.make Musketeer ~pos :: enemies, pickups)
        | Health -> (enemies, Pickup.make Health ~pos :: pickups)
        | Ammo -> (enemies, Pickup.make Ammo ~pos :: pickups))
      (Level.entities level) ([], [])
  in
  {
    level;
    player = Player.spawn level;
    enemies;
    pickups;
    health = max_health;
    pistol = Weapon.make Pistol ~ammo:starting_ammo;
    cutlass = Weapon.make Cutlass ~ammo:0;
    holding = Pistol;
    status = Playing;
  }

let next_level level g =
  {
    (init level) with
    health = g.health;
    pistol = g.pistol;
    cutlass = g.cutlass;
    holding = g.holding;
  }

let level g = g.level
let player g = g.player
let enemies g = g.enemies
let pickups g = g.pickups
let health g = g.health
let weapon g = match g.holding with Pistol -> g.pistol | Cutlass -> g.cutlass
let status g = g.status

(** [shoot (input : Input.t) g] is [g] after the player fires, if [fire] is held
    and the weapon in hand is ready: it starts its cooldown and uses a shot if
    it takes ammo, and the enemy it hits, if any, takes its damage. *)
let shoot (input : Input.t) g =
  let w = weapon g in
  if not (input.fire && Weapon.can_fire w) then g
  else
    let hit =
      Weapon.hitscan g.level w ~origin:(Player.pos g.player)
        ~angle:(Player.angle g.player) g.enemies
    in
    let enemies =
      match hit with
      | None -> g.enemies
      | Some i ->
          List.mapi
            (fun j e -> if i = j then Enemy.damage (Weapon.damage w) e else e)
            g.enemies
    in
    let fired = Weapon.fire w in
    match g.holding with
    | Pistol -> { g with pistol = fired; enemies }
    | Cutlass -> { g with cutlass = fired; enemies }

(** [step_enemies ~dt g] is [g] after every enemy takes its turn, with the
    damage they dealt taken off the player's health, which stops at 0. *)
let step_enemies ~dt g =
  let player = Player.pos g.player in
  let enemies, damage =
    List.fold_right
      (fun e (enemies, damage) ->
        let e, d = Enemy.step g.level ~player ~dt e in
        (e :: enemies, damage + d))
      g.enemies ([], 0)
  in
  { g with enemies; health = max 0 (g.health - damage) }

(** [collect g] is [g] after the player picks up every pickup they touch. Ammo
    goes to the pistol even while the cutlass is out, so it is never wasted. *)
let collect g =
  let taken, left =
    List.partition (Pickup.touches (Player.pos g.player)) g.pickups
  in
  let health, pistol =
    List.fold_left
      (fun (health, pistol) pk -> Pickup.apply pk ~health ~max_health pistol)
      (g.health, g.pistol) taken
  in
  { g with pickups = left; health; pistol }

(** [update_status g] is [g] with [status] matching its health and where the
    player stands. Dying wins over reaching the exit in the same step. *)
let update_status g =
  let status =
    if g.health = 0 then Dead
    else if Level.is_exit g.level (Player.pos g.player) then Level_complete
    else Playing
  in
  { g with status }

(* The player moves and switches weapons first, so shots, enemy attacks, and
   pickups all use where the player ends up and what they hold this step. Both
   weapons cool down before firing, so a shot is never delayed by a whole extra
   step. Once the level is won or lost nothing moves. *)
let step (input : Input.t) ~dt g =
  if g.status <> Playing then g
  else
    let g =
      {
        g with
        player = Player.step g.level input ~dt g.player;
        pistol = Weapon.step ~dt g.pistol;
        cutlass = Weapon.step ~dt g.cutlass;
        holding =
          (if input.pistol then Pistol
           else if input.cutlass then Cutlass
           else if input.swap then
             match g.holding with Pistol -> Cutlass | Cutlass -> Pistol
           else g.holding);
      }
    in
    g |> shoot input |> step_enemies ~dt |> collect |> update_status
