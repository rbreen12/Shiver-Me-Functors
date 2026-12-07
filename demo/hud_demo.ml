open Smf_core
open Smf_view

(* Shows the HUD over level 1 before Game tracks health: every 2 s the player
   takes damage (refilling at 0), every 5 s they pick up health and ammo, and
   Space fires the pistol. *)
let () =
  match Level.load "levels/level1.txt" with
  | Error e ->
      prerr_endline (Level.error_to_string e);
      exit 1
  | Ok level ->
      Window.init ~title:"Shiver Me Functors: HUD demo";
      let rec loop game hud health weapon hurt_clock pickup_clock =
        if not (Window.should_close ()) then (
          let input = Window.poll_input () in
          let dt = min 0.05 (Window.frame_time ()) in
          let game = Game.step input ~dt game in
          let hurt_clock = hurt_clock +. dt
          and pickup_clock = pickup_clock +. dt in
          let health, hurt_clock =
            if hurt_clock < 2. then (health, hurt_clock)
            else ((if health <= 15 then Game.max_health else health - 15), 0.)
          in
          let health, weapon, pickup_clock =
            if pickup_clock < 5. then (health, weapon, pickup_clock)
            else
              (min Game.max_health (health + 25), Weapon.add_ammo 5 weapon, 0.)
          in
          let weapon = Weapon.step ~dt weapon in
          let weapon =
            if input.fire && Weapon.can_fire weapon then Weapon.fire weapon
            else weapon
          in
          let hud = Hud.step ~health ~ammo:(Weapon.ammo weapon) ~dt hud in
          Window.draw_frame (fun () ->
              Renderer.draw game;
              Hud.draw hud ~health ~max_health:Game.max_health weapon);
          loop game hud health weapon hurt_clock pickup_clock)
      in
      let weapon = Weapon.make Weapon.Pistol ~ammo:12 in
      loop (Game.init level)
        (Hud.init ~health:Game.max_health ~ammo:(Weapon.ammo weapon))
        Game.max_health weapon 0. 0.;
      Window.close ()
