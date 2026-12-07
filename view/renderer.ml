open Smf_core

type strip = { top : int; height : int; color : Window.color }

(** Field of view: 60 degrees. *)
let fov = Float.pi /. 3.

let ceiling_color = { Window.r = 70; g = 70; b = 80 }
let floor_color = { Window.r = 100; g = 85; b = 70 }

(** [base_color w] is the unshaded color of wall type [w]. *)
let base_color = function
  | Level.Stone -> { Window.r = 160; g = 160; b = 170 }
  | Level.Wood -> { Window.r = 170; g = 110; b = 50 }

(** [change_shade f c] is [c] with each channel multiplied by [f], rounded down.
    Requires: [0. <= f <= 1.]. *)
let change_shade f (c : Window.color) =
  let s x = int_of_float (float_of_int x *. f) in
  { Window.r = s c.r; g = s c.g; b = s c.b }

(** [darken_horizontal s] is the brightness factor for side [s]: [0.7] for
    [Horizontal] and [1.0] for [Vertical], so corners are visible. *)
let darken_horizontal = function
  | Raycaster.Vertical -> 1.0
  | Raycaster.Horizontal -> 0.7

(** [distance_factor d] is in [(0, 1\]]: [1.] at distance [0.], falling as [d]
    grows. Requires: [d >= 0.]. *)
let distance_factor d = 1. /. (1. +. (0.15 *. d))

let strip (hit : Raycaster.hit) ~screen_height =
  let screen = float_of_int screen_height in
  (* Clamp before converting, so a tiny distance can't overflow the int. *)
  let full = Float.min screen (screen /. hit.distance) in
  let height = int_of_float (Float.round full) in
  let top = (screen_height - height) / 2 in
  let shade = darken_horizontal hit.side *. distance_factor hit.distance in
  { top; height; color = change_shade shade (base_color hit.wall) }

type sprite = {
  pos : Vec.t;
  radius : float;
  world_height : float;
  art : Sprite_art.t;
  frame : Enemy.frame;
}

let enemy_height = 0.8
let pickup_height = 0.45

let enemy_sprite e =
  {
    pos = Enemy.pos e;
    radius = Enemy.radius;
    world_height = enemy_height;
    art = Sprite_art.for_kind (Enemy.kind e);
    frame = Enemy.frame e;
  }

let pickup_sprite pk =
  {
    pos = Pickup.pos pk;
    radius = Pickup.radius;
    world_height = pickup_height;
    art = Sprite_art.for_pickup (Pickup.kind pk);
    frame = Enemy.Idle;
  }

let portal_height = 0.95

(** One full turn of the portal's spiral every [portal_period] seconds. *)
let portal_period = 2.

let exit_pos lvl =
  (* [Level] keeps the exit to itself, so find it by asking each cell. A level
     always has exactly one exit, so the search always finds one. *)
  let rec find row col =
    let center =
      { Vec.x = float_of_int col +. 0.5; y = float_of_int row +. 0.5 }
    in
    if Level.is_exit lvl center then center
    else if col + 1 < Level.width lvl then find row (col + 1)
    else if row + 1 < Level.height lvl then find (row + 1) 0
    else invalid_arg "Renderer.exit_pos: level has no exit"
  in
  find 0 0

let exit_sprite lvl ~time =
  {
    pos = exit_pos lvl;
    radius = 0.35;
    world_height = portal_height;
    art = Sprite_art.portal (time /. portal_period);
    frame = Enemy.Idle;
  }

let game_sprites game =
  List.map enemy_sprite (Game.enemies game)
  @ List.map pickup_sprite (Game.pickups game)

(** [pixel_strip ~screen y0 y1 color] is the strip covering screen rows [y0] to
    [y1] clamped to the screen or [None] if none of it is on screen. Clamps as
    floats first so a sprite right in front of the player can't overflow. *)
let pixel_strip ~screen y0 y1 color =
  let clamp y = Float.max 0. (Float.min screen y) in
  let top = int_of_float (Float.round (clamp y0)) in
  let bottom = int_of_float (Float.round (clamp y1)) in
  if bottom > top then Some { top; height = bottom - top; color } else None

(** [column_strips ~screen s p x] is the strips for screen column [x] of sprite
    [s], projected as [p]: one strip per vertical run of same-colored pixels in
    the art column that [x] lands on. *)
let column_strips ~screen s (p : Sprite.t) x =
  let rows = Array.length s.art in
  let cols = String.length s.art.(0) in
  (* Stand on the floor: a wall at this depth ends at [floor_y]. *)
  let floor_y = (screen /. 2.) +. (screen /. p.depth /. 2.) in
  let full = screen /. p.depth *. s.world_height in
  let top = floor_y -. full in
  let pixel = full /. float_of_int rows in
  (* [u] is how far across the sprite column [x]'s center is, from 0 to 1. *)
  let left = p.center -. (p.width /. 2.) in
  let u = (float_of_int x +. 0.5 -. left) /. p.width in
  let art_col =
    max 0 (min (cols - 1) (int_of_float (u *. float_of_int cols)))
  in
  let shade = distance_factor p.depth in
  let pixel_at r = s.art.(r).[art_col] in
  (* [run_end c r] is the first row at or after [r] whose pixel isn't [c]. *)
  let rec run_end c r =
    if r < rows && pixel_at r = c then run_end c (r + 1) else r
  in
  let rec runs r acc =
    if r >= rows then List.rev acc
    else
      let c = pixel_at r in
      let e = run_end c r in
      match Sprite_art.color s.frame c with
      | None -> runs e acc
      | Some color -> (
          let y0 = top +. (float_of_int r *. pixel) in
          let y1 = top +. (float_of_int e *. pixel) in
          match pixel_strip ~screen y0 y1 (change_shade shade color) with
          | None -> runs e acc
          | Some st -> runs e ((x, st) :: acc))
  in
  runs 0 []

let sprite_strips player hits ~screen_height sprites =
  let columns = Array.length hits in
  let screen = float_of_int screen_height in
  let project s =
    match Sprite.project player ~fov ~columns ~radius:s.radius s.pos with
    (* Closer than this the sprite is inside the player; skipping it also
       keeps the size math far from overflowing. *)
    | Some p when p.depth > 1e-3 -> Some (s, p)
    | _ -> None
  in
  sprites |> List.filter_map project
  |> List.sort (fun (_, (a : Sprite.t)) (_, (b : Sprite.t)) ->
      Float.compare b.depth a.depth)
  |> List.concat_map (fun (s, p) ->
      let columns = Sprite.visible_columns p hits in
      List.concat_map (column_strips ~screen s p) columns)

let draw_with_sprites game sprites =
  let w = Window.width and h = Window.height in
  Window.fill_rect ~x:0 ~y:0 ~w ~h:(h / 2) ceiling_color;
  Window.fill_rect ~x:0 ~y:(h / 2) ~w ~h:(h - (h / 2)) floor_color;
  let player = Game.player game in
  let hits = Raycaster.cast_screen (Game.level game) player ~fov ~columns:w in
  Array.iteri
    (fun x hit ->
      let s = strip hit ~screen_height:h in
      Window.fill_rect ~x ~y:s.top ~w:1 ~h:s.height s.color)
    hits;
  List.iter
    (fun (x, s) -> Window.fill_rect ~x ~y:s.top ~w:1 ~h:s.height s.color)
    (sprite_strips player hits ~screen_height:h sprites)

let draw game =
  let portal = exit_sprite (Game.level game) ~time:(Window.time ()) in
  draw_with_sprites game (portal :: game_sprites game);
  Weapon_view.draw (Game.weapon game)
