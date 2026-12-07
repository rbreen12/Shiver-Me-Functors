open Smf_core

type t = {
  last_health : int;
  last_ammo : int option;
  flash : float;
  health_gain : int * float;
  ammo_gain : int * float;
}
(** AF: the HUD last saw [last_health] and [last_ammo], and flashes for [flash]
    more seconds. A gain [(n, s)] shows "+n" for [s] more seconds. RI: [flash]
    and both gains' seconds are [>= 0.]. *)

type element =
  | Text of {
      x : int;
      y : int;
      size : int;
      text : string;
      color : Window.color;
    }
  | Rect of { x : int; y : int; w : int; h : int; color : Window.color }

(** Seconds the edges flash red after the player is hurt. *)
let flash_time = 0.3

(** Height of the dark bar along the bottom, in pixels. *)
let bar_height = 36

(** Thickness of the red flash along each edge, in pixels. *)
let flash_thickness = 8

let text_size = 20
let bar_color = { Window.r = 20; g = 20; b = 25 }
let text_color = { Window.r = 230; g = 230; b = 230 }
let warning_color = { Window.r = 230; g = 60; b = 50 }
let flash_color = { Window.r = 200; g = 30; b = 30 }

(** Seconds a "+N" gain stays on screen. *)
let gain_time = 1.

let gain_color = { Window.r = 90; g = 220; b = 90 }

let init ~health ~ammo =
  {
    last_health = health;
    last_ammo = ammo;
    flash = 0.;
    health_gain = (0, 0.);
    ammo_gain = (0, 0.);
  }

let step ~health ~ammo ~dt hud =
  let tick (n, s) = (n, Float.max 0. (s -. dt)) in
  let gain diff old = if diff > 0 then (diff, gain_time) else tick old in
  let ammo_diff =
    match (ammo, hud.last_ammo) with
    | Some now, Some before -> now - before
    | _ -> 0
  in
  {
    last_health = health;
    last_ammo = ammo;
    flash =
      (if health < hud.last_health then flash_time
       else Float.max 0. (hud.flash -. dt));
    health_gain = gain (health - hud.last_health) hud.health_gain;
    ammo_gain = gain ammo_diff hud.ammo_gain;
  }

let elements hud ~health ~max_health w =
  let w_px = Window.width and h_px = Window.height in
  let bar_top = h_px - bar_height in
  let text_y = bar_top + ((bar_height - text_size) / 2) in
  let name =
    match Weapon.kind w with Pistol -> "Pistol" | Cutlass -> "Cutlass"
  in
  let weapon =
    match Weapon.ammo w with
    | Some n -> Printf.sprintf "%s  Ammo %d" name n
    | None -> name
  in
  let flash =
    if hud.flash <= 0. then []
    else
      let t = flash_thickness in
      [
        Rect { x = 0; y = 0; w = w_px; h = t; color = flash_color };
        Rect { x = 0; y = bar_top - t; w = w_px; h = t; color = flash_color };
        Rect { x = 0; y = 0; w = t; h = bar_top; color = flash_color };
        Rect { x = w_px - t; y = 0; w = t; h = bar_top; color = flash_color };
      ]
  in
  let gain x (n, s) =
    if s <= 0. then []
    else
      [
        Text
          {
            x;
            y = text_y;
            size = text_size;
            text = Printf.sprintf "+%d" n;
            color = gain_color;
          };
      ]
  in
  flash
  @ [
      Rect { x = 0; y = bar_top; w = w_px; h = bar_height; color = bar_color };
      Text
        {
          x = 16;
          y = text_y;
          size = text_size;
          text = Printf.sprintf "Health %d" health;
          color =
            (if health * 4 <= max_health then warning_color else text_color);
        };
      Text
        {
          x = w_px - 200;
          y = text_y;
          size = text_size;
          text = weapon;
          color = text_color;
        };
    ]
  @ gain 150 hud.health_gain
  @ gain (w_px - 250) hud.ammo_gain

let draw hud ~health ~max_health w =
  List.iter
    (function
      | Text { x; y; size; text; color } ->
          Window.draw_text ~x ~y ~size text color
      | Rect { x; y; w; h; color } -> Window.fill_rect ~x ~y ~w ~h color)
    (elements hud ~health ~max_health w)
