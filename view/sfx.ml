open Smf_core

type cue =
  | Gunshot
  | Swing
  | Health_pickup
  | Ammo_pickup
  | Hurt
  | Victory
  | Death

let all = [ Gunshot; Swing; Health_pickup; Ammo_pickup; Hurt; Victory; Death ]

let file = function
  | Gunshot -> "sounds/pistol.wav"
  | Swing -> "sounds/cutlass_swing.wav"
  | Health_pickup -> "sounds/health_pickup.wav"
  | Ammo_pickup -> "sounds/ammo_pickup.wav"
  | Hurt -> "sounds/player_hurt.wav"
  | Victory -> "sounds/victory.wav"
  | Death -> "sounds/death.wav"

let cues ~before ~after ~last_level =
  if after == before then []
  else
    let w = Game.weapon after in
    (* [Weapon.recoil] is exactly 1 only on the step that fired, since every
       step cools the weapon before firing. *)
    let fired = Weapon.recoil w >= 1. in
    let still_there pk =
      List.exists
        (fun pk' ->
          Pickup.kind pk' = Pickup.kind pk && Pickup.pos pk' = Pickup.pos pk)
        (Game.pickups after)
    in
    let collected =
      List.filter (fun pk -> not (still_there pk)) (Game.pickups before)
    in
    let started_playing = Game.status before = Playing in
    List.concat
      [
        (if not fired then []
         else
           match Weapon.kind w with
           | Pistol -> [ Gunshot ]
           | Cutlass -> [ Swing ]);
        List.map
          (fun pk ->
            match Pickup.kind pk with
            | Health -> Health_pickup
            | Ammo -> Ammo_pickup)
          collected;
        (if started_playing && Game.status after = Dead then [ Death ]
         else if Game.health after < Game.health before then [ Hurt ]
         else []);
        (if last_level && started_playing && Game.status after = Level_complete
         then [ Victory ]
         else []);
      ]
