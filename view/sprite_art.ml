open Smf_core

type t = string array

(* K hat/boots, S skin, E eyes, R red stripe, W white stripe, B trousers, 
  X cutlass blade. *)
let deckhand =
  [|
    "....KKKKKKKK....";
    "...KKKKKKKKKK...";
    "....SSSSSSSS....";
    "....SEESSEES....";
    "....SSSSSSSS....";
    ".....SSKKSS.....";
    "......SSSS......";
    "...RWRWRWRWRW...";
    "..RWRWRWRWRWRW..";
    "..SRWRWRWRWRWS..";
    "..S.RWRWRWRW.S..";
    "..S.BBBBBBBB.SXX";
    "....BBBBBBBB..X.";
    "....BB....BB....";
    "....BB....BB....";
    "...KKK....KKK...";
  |]

(* L blue coat, G gold trim, T musket stock. *)
let musketeer =
  [|
    "......KKKK......";
    "....KKKKKKKK....";
    "..GKKKKKKKKKKG..";
    "....SSSSSSSS....";
    "....SEESSEES....";
    "....SSSSSSSS....";
    ".....SKKKKS.....";
    "...LLLLGGLLLL...";
    "..LLLLLGGLLLLLTT";
    "..SLLLLGGLLLLTT.";
    "..S.LLLGGLLLT...";
    "....LLLLLLLL....";
    "....KKKKKKKK....";
    "....KK....KK....";
    "....KK....KK....";
    "...KKK....KKK...";
  |]

(* T dark wood, C light wood, W white, R red cross. 16 wide and 12 tall, so a
   crate is wider than it is tall. *)
let health_crate =
  [|
    "TTTTTTTTTTTTTTTT";
    "TCCCCCCCCCCCCCCT";
    "TCWWWWWWWWWWWWCT";
    "TCWWWWWRRWWWWWCT";
    "TCWWWWWRRWWWWWCT";
    "TCWWWRRRRRRWWWCT";
    "TCWWWRRRRRRWWWCT";
    "TCWWWWWRRWWWWWCT";
    "TCWWWWWRRWWWWWCT";
    "TCWWWWWWWWWWWWCT";
    "TCCCCCCCCCCCCCCT";
    "TTTTTTTTTTTTTTTT";
  |]

(* K cannonballs piled on a crate with G brass bands. *)
let ammo_crate =
  [|
    "....KK....KK....";
    "...KKKK..KKKK...";
    "...KKKK..KKKK...";
    "TTTTTTTTTTTTTTTT";
    "TCCCCCCCCCCCCCCT";
    "TGGGGGGGGGGGGGGT";
    "TCCCCCCCCCCCCCCT";
    "TCCCCCCCCCCCCCCT";
    "TGGGGGGGGGGGGGGT";
    "TCCCCCCCCCCCCCCT";
    "TCCCCCCCCCCCCCCT";
    "TTTTTTTTTTTTTTTT";
  |]

(* P dark rim, V violet, M magenta, Q cyan, Z white core. Built from math
   rather than drawn by hand: a point is in the portal if it is inside the
   oval, and which arm of the spiral it lies on picks its color. *)
let portal_cols = 14
let portal_rows = 20
let portal_arms = [| 'V'; 'M'; 'V'; 'Q' |]

let portal phase =
  let cx = float_of_int portal_cols /. 2.
  and cy = float_of_int portal_rows /. 2. in
  let pixel row col =
    (* Distance from the center in oval units: 1 is on the rim. *)
    let dx = (float_of_int col +. 0.5 -. cx) /. cx in
    let dy = (float_of_int row +. 0.5 -. cy) /. cy in
    let d = Float.sqrt ((dx *. dx) +. (dy *. dy)) in
    if d > 1. then '.'
    else if d > 0.82 then 'P'
    else if d < 0.18 then 'Z'
    else
      (* Turning angle plus distance traces a spiral; adding [phase] spins it. *)
      let turn =
        (Float.atan2 dy dx /. (2. *. Float.pi)) +. (1.5 *. d) +. phase
      in
      let n = Array.length portal_arms in
      let arm = int_of_float (Float.floor (turn *. float_of_int n)) in
      portal_arms.(((arm mod n) + n) mod n)
  in
  Array.init portal_rows (fun row -> String.init portal_cols (pixel row))

let for_kind k =
  match k with Enemy.Deckhand -> deckhand | Enemy.Musketeer -> musketeer

let for_pickup k =
  match k with Pickup.Health -> health_crate | Pickup.Ammo -> ammo_crate

let base c : Window.color =
  match c with
  | 'K' -> { r = 27; g = 27; b = 31 }
  | 'S' -> { r = 224; g = 180; b = 138 }
  | 'E' -> { r = 17; g = 17; b = 17 }
  | 'R' -> { r = 184; g = 50; b = 47 }
  | 'W' -> { r = 238; g = 238; b = 238 }
  | 'B' -> { r = 58; g = 63; b = 107 }
  | 'L' -> { r = 47; g = 95; b = 168 }
  | 'G' -> { r = 216; g = 176; b = 74 }
  | 'T' -> { r = 107; g = 74; b = 43 }
  | 'X' -> { r = 210; g = 215; b = 220 }
  | 'C' -> { r = 160; g = 112; b = 64 }
  | 'P' -> { r = 60; g = 20; b = 90 }
  | 'V' -> { r = 140; g = 70; b = 230 }
  | 'M' -> { r = 210; g = 90; b = 220 }
  | 'Q' -> { r = 90; g = 220; b = 240 }
  | 'Z' -> { r = 245; g = 235; b = 255 }
  | _ -> { r = 255; g = 0; b = 255 }

let color frame c =
  if c = '.' then None
  else
    let { Window.r; Window.g; Window.b } = base c in
    match frame with
    | Enemy.Hurt -> Some { Window.r = (r + 255) / 2; g = g / 2; b = b / 2 }
    | Enemy.Dead ->
        let grey = (r + g + b) / 6 in
        Some { Window.r = grey; Window.g = grey; Window.b = grey }
    | Enemy.Idle | Enemy.Moving | Enemy.Attacking ->
        Some { Window.r; Window.g; Window.b }
