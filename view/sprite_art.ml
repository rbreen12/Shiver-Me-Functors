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

(* The exit: a rope ladder (T rails, C rungs) with a V green flag on top. *)
let exit_ladder =
  [|
    "TVVVVV.T";
    "TVVV...T";
    "TCCCCCCT";
    "T......T";
    "TCCCCCCT";
    "T......T";
    "TCCCCCCT";
    "T......T";
    "TCCCCCCT";
    "T......T";
  |]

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
  | 'V' -> { r = 60; g = 190; b = 80 }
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
