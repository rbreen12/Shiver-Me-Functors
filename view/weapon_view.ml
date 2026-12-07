open Smf_core

type rect = { x : int; y : int; w : int; h : int; color : Window.color }

(* Seen from behind, barrel pointing away. K iron barrel with an X highlight,
   G brass, T dark wood, C light wood, S the player's hand. *)
let pistol_art =
  [|
    ".....GG.....";
    ".....KX.....";
    ".....KX.....";
    ".....KX.....";
    "....KKXK....";
    "....KKXK....";
    "....GGGG....";
    "...TTCCTT...";
    "...TCCCCT...";
    "...TCCCCT...";
    "....TCCT....";
    "...SSSSSS...";
    "..SSSSSSSS..";
    "..SSSSSSSS..";
    "..SSSSSSSS..";
    "...SSSSSS...";
  |]

(* Y yellow and O orange, drawn just above the muzzle. *)
let flash_art =
  [|
    "....Y..Y....";
    "..Y.OYYO.Y..";
    "...OYYYYO...";
    "..YOYYYYOY..";
    "...OYYYYO...";
  |]

let cutlass_art =
  [|
    "......X.....";
    ".....XXX....";
    ".....XXX....";
    ".....XXX....";
    ".....XXX....";
    ".....XXX....";
    ".....XXX....";
    ".....XXX....";
    ".....XXX....";
    "...GGGGGGG..";
    "....G.T.G...";
    "......T.....";
    "....SSSSS...";
    "...SSSSSSS..";
    "...SSSSSSS..";
    "....SSSSS...";
  |]

(** Screen pixels per art pixel. *)
let scale = 8

(** Leaves room for the HUD bar along the bottom of the screen. *)
let bottom = Window.height - 36

(** How far a weapon moves at full recoil, in screen pixels. *)
let pistol_kick = 16

let swing_x = -40
let swing_y = -24

(** A flash shows only while recoil is above this, the first moment of the
    cooldown. *)
let flash_above = 0.75

(** [color c] is the color of art pixel [c], or [None] if it is transparent. *)
let color c =
  match c with
  | 'Y' -> Some { Window.r = 250; g = 220; b = 90 }
  | 'O' -> Some { Window.r = 240; g = 140; b = 40 }
  | c -> Sprite_art.color Enemy.Idle c

(** [art_rects art ~left ~top] is one rectangle per run of same-colored pixels
    in each row of [art], drawn [scale] times larger with its top left at
    ([left], [top]). Runs go across rows, so a 12-pixel-wide art row is at most
    a few rectangles. *)
let art_rects art ~left ~top =
  let row_rects r line =
    let n = String.length line in
    let rec runs i acc =
      if i >= n then List.rev acc
      else
        let c = line.[i] in
        let rec run_end j =
          if j < n && line.[j] = c then run_end (j + 1) else j
        in
        let e = run_end i in
        match color c with
        | None -> runs e acc
        | Some color ->
            let rect =
              {
                x = left + (i * scale);
                y = top + (r * scale);
                w = (e - i) * scale;
                h = scale;
                color;
              }
            in
            runs e (rect :: acc)
    in
    runs 0 []
  in
  List.concat (List.mapi row_rects (Array.to_list art))

let rects w =
  let recoil = Float.max 0. (Float.min 1. (Weapon.recoil w)) in
  let art, dx, dy =
    match Weapon.kind w with
    | Weapon.Pistol ->
        (pistol_art, 0, int_of_float (recoil *. float pistol_kick))
    | Weapon.Cutlass ->
        ( cutlass_art,
          int_of_float (recoil *. float swing_x),
          int_of_float (recoil *. float swing_y) )
  in
  let width = String.length art.(0) * scale in
  let left = ((Window.width - width) / 2) + dx in
  let top = bottom - (Array.length art * scale) + dy in
  let flash =
    match Weapon.kind w with
    | Weapon.Pistol when recoil > flash_above ->
        art_rects flash_art ~left ~top:(top - (Array.length flash_art * scale))
    | _ -> []
  in
  art_rects art ~left ~top @ flash

let draw w =
  List.iter
    (fun { x; y; w; h; color } -> Window.fill_rect ~x ~y ~w ~h color)
    (rects w)
