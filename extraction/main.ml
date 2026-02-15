(* UCI protocol handler for ChessRocq engine *)

(* Note: The extracted List module shadows OCaml's Stdlib.List.
   We use Stdlib.List explicitly for OCaml stdlib list functions. *)

open Types
open Bitboard
open Board
open MoveGen
open Engine

(* ---- Utility ---- *)

let uint63_to_int x = Uint63.to_int_min x 0x3FFFFFFF

let sq_to_string sq =
  let f = uint63_to_int (sq_file sq) in
  let r = uint63_to_int (sq_rank sq) in
  let fc = Char.chr (f + Char.code 'a') in
  let rc = Char.chr (r + Char.code '1') in
  Printf.sprintf "%c%c" fc rc

let string_to_sq s =
  if String.length s >= 2 then
    let f = Char.code s.[0] - Char.code 'a' in
    let r = Char.code s.[1] - Char.code '1' in
    if f >= 0 && f <= 7 && r >= 0 && r <= 7 then
      Some (square_of_fr (Uint63.of_int f) (Uint63.of_int r))
    else None
  else None

let move_to_uci m =
  let from_str = sq_to_string m.move_from in
  let to_str = sq_to_string m.move_to in
  let promo = match m.move_flag with
    | FlagPromoteKnight -> "n"
    | FlagPromoteBishop -> "b"
    | FlagPromoteRook -> "r"
    | FlagPromoteQueen -> "q"
    | _ -> ""
  in
  from_str ^ to_str ^ promo

let find_legal_move pos uci_str =
  let moves = gen_legal_moves pos in
  let rec find = function
    | [] -> None
    | m :: rest -> if move_to_uci m = uci_str then Some m else find rest
  in
  find moves

(* ---- FEN parser ---- *)

let empty_position () = {
  white_pawns = bb_empty; white_knights = bb_empty;
  white_bishops = bb_empty; white_rooks = bb_empty;
  white_queens = bb_empty; white_king = bb_empty;
  black_pawns = bb_empty; black_knights = bb_empty;
  black_bishops = bb_empty; black_rooks = bb_empty;
  black_queens = bb_empty; black_king = bb_empty;
  side_to_move = White;
  castling = Uint63.of_int 0;
  en_passant = Uint63.of_int 64;
  halfmove = Uint63.of_int 0;
  fullmove = Uint63.of_int 1;
}

let parse_fen fen_str =
  let parts = String.split_on_char ' ' fen_str in
  match parts with
  | [] -> start_position
  | piece_str :: rest ->
    let pos = ref (empty_position ()) in
    let sq = ref 56 in
    String.iter (fun c ->
      if c = '/' then
        sq := !sq - 16
      else if c >= '1' && c <= '8' then
        sq := !sq + (Char.code c - Char.code '0')
      else begin
        let s = Uint63.of_int !sq in
        (match c with
         | 'P' -> pos := place_piece !pos White Pawn s
         | 'N' -> pos := place_piece !pos White Knight s
         | 'B' -> pos := place_piece !pos White Bishop s
         | 'R' -> pos := place_piece !pos White Rook s
         | 'Q' -> pos := place_piece !pos White Queen s
         | 'K' -> pos := place_piece !pos White King s
         | 'p' -> pos := place_piece !pos Black Pawn s
         | 'n' -> pos := place_piece !pos Black Knight s
         | 'b' -> pos := place_piece !pos Black Bishop s
         | 'r' -> pos := place_piece !pos Black Rook s
         | 'q' -> pos := place_piece !pos Black Queen s
         | 'k' -> pos := place_piece !pos Black King s
         | _ -> ());
        sq := !sq + 1
      end
    ) piece_str;
    let rest1 = match rest with
      | stm :: r ->
        pos := (if stm = "b" then { !pos with side_to_move = Black }
                else { !pos with side_to_move = White });
        r
      | [] -> []
    in
    let rest2 = match rest1 with
      | castle_str :: r ->
        let cr = ref 0 in
        String.iter (fun c ->
          match c with
          | 'K' -> cr := !cr lor 1
          | 'Q' -> cr := !cr lor 2
          | 'k' -> cr := !cr lor 4
          | 'q' -> cr := !cr lor 8
          | _ -> ()
        ) castle_str;
        pos := { !pos with castling = Uint63.of_int !cr };
        r
      | [] -> []
    in
    let rest3 = match rest2 with
      | ep_str :: r ->
        (match string_to_sq ep_str with
         | Some ep_sq -> pos := { !pos with en_passant = ep_sq }
         | None -> pos := { !pos with en_passant = Uint63.of_int 64 });
        r
      | [] -> []
    in
    (match rest3 with
     | hm :: fm :: _ ->
       pos := { !pos with
         halfmove = Uint63.of_int (int_of_string hm);
         fullmove = Uint63.of_int (int_of_string fm) }
     | hm :: _ ->
       pos := { !pos with halfmove = Uint63.of_int (int_of_string hm) }
     | [] -> ());
    !pos

(* ---- List length in OCaml (not from extracted List module) ---- *)
let rec list_length = function
  | [] -> 0
  | _ :: rest -> 1 + list_length rest

(* ---- UCI protocol loop ---- *)

let () =
  let pos = ref start_position in
  let default_depth = 4 in
  try while true do
    let line = input_line stdin in
    let tokens = String.split_on_char ' ' line in
    match tokens with
    | ["uci"] ->
      print_endline "id name ChessRocq";
      print_endline "id author ChessRocq";
      print_endline "uciok";
      flush stdout

    | ["isready"] ->
      print_endline "readyok";
      flush stdout

    | ["ucinewgame"] ->
      pos := start_position

    | "position" :: rest ->
      let (new_pos, move_tokens) =
        match rest with
        | "startpos" :: r -> (start_position, r)
        | "fen" :: fen_parts ->
          let rec collect_fen acc = function
            | [] -> (String.concat " " (Stdlib.List.rev acc), [])
            | "moves" :: r -> (String.concat " " (Stdlib.List.rev acc), "moves" :: r)
            | x :: r -> collect_fen (x :: acc) r
          in
          let (fen_str, r) = collect_fen [] fen_parts in
          (parse_fen fen_str, r)
        | _ -> (!pos, rest)
      in
      let apply_moves p = function
        | "moves" :: move_list ->
          Stdlib.List.fold_left (fun p mv_str ->
            match find_legal_move p mv_str with
            | Some m -> make_move p m
            | None -> p
          ) p move_list
        | _ -> p
      in
      pos := apply_moves new_pos move_tokens

    | "go" :: params ->
      let explicit_depth = ref 0 in
      let wtime = ref 0 in
      let btime = ref 0 in
      let rec parse_params = function
        | "depth" :: d :: rest ->
          explicit_depth := int_of_string d;
          parse_params rest
        | "wtime" :: t :: rest ->
          wtime := (try int_of_string t with _ -> 0);
          parse_params rest
        | "btime" :: t :: rest ->
          btime := (try int_of_string t with _ -> 0);
          parse_params rest
        | "winc" :: _ :: rest | "binc" :: _ :: rest
        | "movestogo" :: _ :: rest | "movetime" :: _ :: rest ->
          parse_params rest
        | _ :: rest -> parse_params rest
        | [] -> ()
      in
      parse_params params;
      let depth =
        if !explicit_depth > 0 then !explicit_depth
        else
          let our_time = match (!pos).side_to_move with
            | White -> !wtime
            | Black -> !btime
          in
          if our_time <= 0 then default_depth  (* no time info: use default *)
          else if our_time >= 60000 then 5
          else if our_time >= 20000 then 4
          else if our_time >= 5000 then 3
          else 2
      in
      (match engine_move !pos depth with
       | Some m ->
         Printf.printf "bestmove %s\n" (move_to_uci m);
         flush stdout
       | None ->
         Printf.printf "bestmove 0000\n";
         flush stdout)

    | ["quit"] | ["exit"] ->
      raise Exit

    | ["d"] | ["display"] ->
      for r = 7 downto 0 do
        for f = 0 to 7 do
          let sq = Uint63.of_int (r * 8 + f) in
          let c = match piece_at !pos sq with
            | Some { piece_color = White; piece_kind = Pawn } -> "P"
            | Some { piece_color = White; piece_kind = Knight } -> "N"
            | Some { piece_color = White; piece_kind = Bishop } -> "B"
            | Some { piece_color = White; piece_kind = Rook } -> "R"
            | Some { piece_color = White; piece_kind = Queen } -> "Q"
            | Some { piece_color = White; piece_kind = King } -> "K"
            | Some { piece_color = Black; piece_kind = Pawn } -> "p"
            | Some { piece_color = Black; piece_kind = Knight } -> "n"
            | Some { piece_color = Black; piece_kind = Bishop } -> "b"
            | Some { piece_color = Black; piece_kind = Rook } -> "r"
            | Some { piece_color = Black; piece_kind = Queen } -> "q"
            | Some { piece_color = Black; piece_kind = King } -> "k"
            | None -> "."
          in
          Printf.printf "%s " c
        done;
        Printf.printf "\n"
      done;
      Printf.printf "Side: %s\n"
        (match (!pos).side_to_move with White -> "white" | Black -> "black");
      Printf.printf "Moves: %d\n" (list_length (gen_legal_moves !pos));
      flush stdout

    | "perft" :: [d_str] ->
      let d = int_of_string d_str in
      let rec perft p depth =
        if depth = 0 then 1
        else
          let moves = gen_legal_moves p in
          let rec sum_perft acc = function
            | [] -> acc
            | m :: rest -> sum_perft (acc + perft (make_move p m) (depth - 1)) rest
          in
          sum_perft 0 moves
      in
      let count = perft !pos d in
      Printf.printf "Nodes: %d\n" count;
      flush stdout

    | _ -> ()

  done with
  | Exit -> ()
  | End_of_file -> ()
