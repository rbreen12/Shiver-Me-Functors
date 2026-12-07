open Smf_core

type t = { last_health : int; flash : float }
(** AF: the HUD last saw [last_health], and flashes for [flash] more seconds.
    RI: [flash >= 0.]. *)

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
let init ~health = { last_health = health; flash = 0. }

let step ~health ~dt hud =
  let flash = Float.max 0. (hud.flash -. dt) in
  {
    last_health = health;
    flash = (if health < hud.last_health then flash_time else flash);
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

let draw hud ~health ~max_health w =
  List.iter
    (function
      | Text { x; y; size; text; color } ->
          Window.draw_text ~x ~y ~size text color
      | Rect { x; y; w; h; color } -> Window.fill_rect ~x ~y ~w ~h color)
    (elements hud ~health ~max_health w)
