(* Level.load reads files, so put the levels in the page's in-memory ones. *)
let () =
  List.iter
    (fun (name, content) -> Js_of_ocaml.Sys_js.create_file ~name ~content)
    Levels.files;
  Smf_web_view.Frame.run (fun () ->
      let module _ = Game_main.Run () in
      ())
