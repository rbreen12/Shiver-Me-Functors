type status = Playing | Level_complete | Dead

type t = {
  level : Level.t;
  player : Player.t;
  enemies : Enemy.t list;
  pickups : Pickup.t list;
  health : int;
  weapon : Weapon.t;
  status : status;
}
(** AF: the player stands in [level] with [health] left, holding [weapon].
    [enemies] are every enemy in the level, dead ones included, and [pickups]
    are the ones not yet collected. RI: [0 <= health <= max_health]; [enemies]
    stays in the order of {!Level.entities}; [status] is [Dead] if [health = 0],
    otherwise [Level_complete] if the player is in the exit cell, otherwise
    [Playing]. *)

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
    weapon = Weapon.make Pistol ~ammo:starting_ammo;
    status = Playing;
  }

let next_level level g =
  { (init level) with health = g.health; weapon = g.weapon }

let level g = g.level
let player g = g.player
let enemies g = g.enemies
let pickups g = g.pickups
let health g = g.health
let weapon g = g.weapon
let status g = g.status

(** [shoot (input : Input.t) g] is [g] after the player fires, if [fire] is held
    and the weapon is ready: the weapon uses a shot, and the enemy it hits, if
    any, takes its damage. *)
let shoot (input : Input.t) g =
  if not (input.fire && Weapon.can_fire g.weapon) then g
  else
    let hit =
      Weapon.hitscan g.level g.weapon ~origin:(Player.pos g.player)
        ~angle:(Player.angle g.player) g.enemies
    in
    let enemies =
      match hit with
      | None -> g.enemies
      | Some i ->
          List.mapi
            (fun j e ->
              if i = j then Enemy.damage (Weapon.damage g.weapon) e else e)
            g.enemies
    in
    { g with weapon = Weapon.fire g.weapon; enemies }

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

(** [collect g] is [g] after the player picks up every pickup they touch. *)
let collect g =
  let taken, left =
    List.partition (Pickup.touches (Player.pos g.player)) g.pickups
  in
  let health, weapon =
    List.fold_left
      (fun (health, weapon) pk -> Pickup.apply pk ~health ~max_health weapon)
      (g.health, g.weapon) taken
  in
  { g with pickups = left; health; weapon }

(** [update_status g] is [g] with [status] matching its health and where the
    player stands. Dying wins over reaching the exit in the same step. *)
let update_status g =
  let status =
    if g.health = 0 then Dead
    else if Level.is_exit g.level (Player.pos g.player) then Level_complete
    else Playing
  in
  { g with status }

(* The player moves first, so shots, enemy attacks, and pickups all use where
   the player ends up this step. The weapon cools down before firing, so a shot
   is never delayed by a whole extra step. Once the level is won or lost
   nothing moves, so the last frame stays on screen. *)
let step input ~dt g =
  if g.status <> Playing then g
  else
    let g =
      {
        g with
        player = Player.step g.level input ~dt g.player;
        weapon = Weapon.step ~dt g.weapon;
      }
    in
    g |> shoot input |> step_enemies ~dt |> collect |> update_status
