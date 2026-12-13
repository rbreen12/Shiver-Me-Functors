open Js_of_ocaml

type _ Effect.t += Next : float Effect.t

let paused = ref true
let next () = Effect.perform Next

(** The browser's clock at the last frame, in milliseconds. *)
let last = ref 0.

let rec resume_next_frame k =
  let on_frame now =
    let now = Js.to_float now in
    let dt = (now -. !last) /. 1000. in
    last := now;
    if !paused then resume_next_frame k else Effect.Deep.continue k dt
  in
  ignore
    (Dom_html.window##requestAnimationFrame (Js.wrap_callback on_frame)
      : Dom_html.animation_frame_request_id)

let run f =
  Effect.Deep.try_with f ()
    {
      effc =
        (fun (type a) (e : a Effect.t) ->
          match e with
          | Next ->
              Some
                (fun (k : (a, unit) Effect.Deep.continuation) ->
                  resume_next_frame k)
          | _ -> None);
    }
