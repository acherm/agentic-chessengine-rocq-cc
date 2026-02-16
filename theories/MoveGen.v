From Stdlib Require Import Uint63 List.
From ChessRocq Require Import Types Bitboard Board Attacks.
Import ListNotations.
Open Scope uint63_scope.

(** * Move Generation *)

(** Helper: is the side's king in check? *)
Definition is_in_check (pos : Position) (c : Color) : bool :=
  let king_bb := get_piece_bb pos c King in
  let king_sq := bb_lsb king_bb in
  let blockers := all_pieces pos in
  is_square_attacked_by
    (white_pawns pos) (black_pawns pos)
    (white_knights pos) (black_knights pos)
    (white_bishops pos) (black_bishops pos)
    (white_rooks pos) (black_rooks pos)
    (white_queens pos) (black_queens pos)
    (white_king pos) (black_king pos)
    blockers king_sq (opp_color c).

(** Is a square attacked by color c in position pos? *)
Definition sq_attacked (pos : Position) (sq : Square) (by_c : Color) : bool :=
  is_square_attacked_by
    (white_pawns pos) (black_pawns pos)
    (white_knights pos) (black_knights pos)
    (white_bishops pos) (black_bishops pos)
    (white_rooks pos) (black_rooks pos)
    (white_queens pos) (black_queens pos)
    (white_king pos) (black_king pos)
    (all_pieces pos) sq by_c.

(** ** Make move: apply a move to a position *)
Definition make_move (pos : Position) (m : Move) : Position :=
  let f := move_from m in
  let t := move_to m in
  let flag := move_flag m in
  let us := side_to_move pos in
  let them := opp_color us in
  match piece_at pos f with
  | None => pos (* invalid move *)
  | Some (mkPiece pc pk) =>
    (* Remove piece from origin *)
    let pos1 := remove_piece_at pos pc pk f in
    (* Remove any captured piece *)
    let pos2 := clear_square pos1 t in
    (* Handle special moves *)
    match flag with
    | FlagEnPassant =>
      let cap_sq := match us with
        | White => sub t 8
        | Black => add t 8
        end in
      let pos3 := clear_square pos2 cap_sq in
      let pos4 := place_piece pos3 pc pk t in
      let pos5 := set_side pos4 them in
      let pos6 := set_en_passant pos5 64 in
      let pos7 := set_halfmove pos6 0 in
      let pos8 := if color_eqb us Black then set_fullmove pos7 (add (fullmove pos7) 1) else pos7 in
      pos8
    | FlagDoublePawn =>
      let pos3 := place_piece pos2 pc pk t in
      let ep_sq := match us with
        | White => add f 8
        | Black => sub f 8
        end in
      let pos4 := set_side pos3 them in
      let pos5 := set_en_passant pos4 ep_sq in
      let pos6 := set_halfmove pos5 0 in
      let pos7 := if color_eqb us Black then set_fullmove pos6 (add (fullmove pos6) 1) else pos6 in
      pos7
    | FlagCastleKing =>
      let pos3 := place_piece pos2 pc pk t in
      (* Move rook *)
      let rook_from := match us with White => sq_h1 | Black => sq_h8 end in
      let rook_to := match us with White => sq_f1 | Black => sq_f8 end in
      let pos4 := remove_piece_at pos3 us Rook rook_from in
      let pos5 := place_piece pos4 us Rook rook_to in
      let cr := match us with
        | White => remove_castle (remove_castle (castling pos) castle_wk) castle_wq
        | Black => remove_castle (remove_castle (castling pos) castle_bk) castle_bq
        end in
      let pos6 := set_castling pos5 cr in
      let pos7 := set_side pos6 them in
      let pos8 := set_en_passant pos7 64 in
      let pos9 := set_halfmove pos8 (add (halfmove pos) 1) in
      let pos10 := if color_eqb us Black then set_fullmove pos9 (add (fullmove pos9) 1) else pos9 in
      pos10
    | FlagCastleQueen =>
      let pos3 := place_piece pos2 pc pk t in
      let rook_from := match us with White => sq_a1 | Black => sq_a8 end in
      let rook_to := match us with White => sq_d1 | Black => sq_d8 end in
      let pos4 := remove_piece_at pos3 us Rook rook_from in
      let pos5 := place_piece pos4 us Rook rook_to in
      let cr := match us with
        | White => remove_castle (remove_castle (castling pos) castle_wk) castle_wq
        | Black => remove_castle (remove_castle (castling pos) castle_bk) castle_bq
        end in
      let pos6 := set_castling pos5 cr in
      let pos7 := set_side pos6 them in
      let pos8 := set_en_passant pos7 64 in
      let pos9 := set_halfmove pos8 (add (halfmove pos) 1) in
      let pos10 := if color_eqb us Black then set_fullmove pos9 (add (fullmove pos9) 1) else pos9 in
      pos10
    | FlagPromoteKnight | FlagPromoteBishop | FlagPromoteRook | FlagPromoteQueen =>
      let promo_kind := promotion_piece flag in
      let pos3 := place_piece pos2 pc promo_kind t in
      let pos4 := set_side pos3 them in
      let pos5 := set_en_passant pos4 64 in
      let pos6 := set_halfmove pos5 0 in
      let pos7 := if color_eqb us Black then set_fullmove pos6 (add (fullmove pos6) 1) else pos6 in
      (* Update castling if rook captured *)
      let cr := castling pos in
      let cr := if eqb t sq_a1 then remove_castle cr castle_wq else cr in
      let cr := if eqb t sq_h1 then remove_castle cr castle_wk else cr in
      let cr := if eqb t sq_a8 then remove_castle cr castle_bq else cr in
      let cr := if eqb t sq_h8 then remove_castle cr castle_bk else cr in
      set_castling pos7 cr
    | FlagNormal =>
      let pos3 := place_piece pos2 pc pk t in
      let pos4 := set_side pos3 them in
      let pos5 := set_en_passant pos4 64 in
      (* Update halfmove clock *)
      let is_capture := bb_test (color_pieces pos them) t in
      let hm := if orb (piecekind_eqb pk Pawn) is_capture then 0
                else add (halfmove pos) 1 in
      let pos6 := set_halfmove pos5 hm in
      let pos7 := if color_eqb us Black then set_fullmove pos6 (add (fullmove pos6) 1) else pos6 in
      (* Update castling rights *)
      let cr := castling pos in
      let cr := if eqb f sq_e1 then remove_castle (remove_castle cr castle_wk) castle_wq else cr in
      let cr := if eqb f sq_e8 then remove_castle (remove_castle cr castle_bk) castle_bq else cr in
      let cr := if eqb f sq_a1 then remove_castle cr castle_wq else cr in
      let cr := if eqb f sq_h1 then remove_castle cr castle_wk else cr in
      let cr := if eqb f sq_a8 then remove_castle cr castle_bq else cr in
      let cr := if eqb f sq_h8 then remove_castle cr castle_bk else cr in
      let cr := if eqb t sq_a1 then remove_castle cr castle_wq else cr in
      let cr := if eqb t sq_h1 then remove_castle cr castle_wk else cr in
      let cr := if eqb t sq_a8 then remove_castle cr castle_bq else cr in
      let cr := if eqb t sq_h8 then remove_castle cr castle_bk else cr in
      set_castling pos7 cr
    end
  end.

(** ** Move generation *)

(** Generate moves from a bitboard of target squares *)
Fixpoint gen_moves_from_targets (from_sq : Square) (targets : Bitboard) (flag : MoveFlag) (fuel : nat) : list Move :=
  match fuel with
  | O => nil
  | S fuel' =>
    if bb_is_empty targets then nil
    else
      let to_sq := bb_lsb targets in
      cons (mkMove from_sq to_sq flag)
           (gen_moves_from_targets from_sq (bb_pop_lsb targets) flag fuel')
  end.

(** Generate pawn moves for one color *)
Definition gen_pawn_moves (pos : Position) : list Move :=
  let us := side_to_move pos in
  let our_pawns := get_piece_bb pos us Pawn in
  let occ := all_pieces pos in
  let enemies := color_pieces pos (opp_color us) in
  let ep := en_passant pos in
  (* Iterate over pawns *)
  let pawn_sqs := bb_to_list our_pawns in
  List.fold_left (fun acc sq =>
    let f := sq_file sq in
    let r := sq_rank sq in
    let moves :=
      match us with
      | White =>
        let fwd := add sq 8 in
        let promo_rank := 7 in  (* rank 7 = 8th rank, 0-indexed *)
        let start_rank := 1 in
        (* Single push *)
        let m1 := if andb (leb fwd 63) (negb (bb_test occ fwd)) then
          if eqb (sq_rank fwd) promo_rank then
            (mkMove sq fwd FlagPromoteQueen) :: (mkMove sq fwd FlagPromoteRook) ::
            (mkMove sq fwd FlagPromoteBishop) :: (mkMove sq fwd FlagPromoteKnight) :: nil
          else (mkMove sq fwd FlagNormal) :: nil
        else nil in
        (* Double push *)
        let fwd2 := add sq 16 in
        let m2 := if andb (andb (eqb r start_rank) (negb (bb_test occ fwd)))
                          (andb (leb fwd2 63) (negb (bb_test occ fwd2))) then
          (mkMove sq fwd2 FlagDoublePawn) :: nil
        else nil in
        (* Captures *)
        let cap_left := if andb (leb 1 f) (leb (add sq 7) 63) then
          let to_sq := add sq 7 in
          if bb_test enemies to_sq then
            if eqb (sq_rank to_sq) promo_rank then
              (mkMove sq to_sq FlagPromoteQueen) :: (mkMove sq to_sq FlagPromoteRook) ::
              (mkMove sq to_sq FlagPromoteBishop) :: (mkMove sq to_sq FlagPromoteKnight) :: nil
            else (mkMove sq to_sq FlagNormal) :: nil
          else if eqb to_sq ep then (mkMove sq to_sq FlagEnPassant) :: nil
          else nil
        else nil in
        let cap_right := if andb (leb (add f 1) 7) (leb (add sq 9) 63) then
          let to_sq := add sq 9 in
          if bb_test enemies to_sq then
            if eqb (sq_rank to_sq) promo_rank then
              (mkMove sq to_sq FlagPromoteQueen) :: (mkMove sq to_sq FlagPromoteRook) ::
              (mkMove sq to_sq FlagPromoteBishop) :: (mkMove sq to_sq FlagPromoteKnight) :: nil
            else (mkMove sq to_sq FlagNormal) :: nil
          else if eqb to_sq ep then (mkMove sq to_sq FlagEnPassant) :: nil
          else nil
        else nil in
        m1 ++ m2 ++ cap_left ++ cap_right
      | Black =>
        let promo_rank := 0 in
        let start_rank := 6 in
        (* Single push *)
        let fwd_ok := leb 8 sq in
        let fwd := sub sq 8 in
        let m1 := if andb fwd_ok (negb (bb_test occ fwd)) then
          if eqb (sq_rank fwd) promo_rank then
            (mkMove sq fwd FlagPromoteQueen) :: (mkMove sq fwd FlagPromoteRook) ::
            (mkMove sq fwd FlagPromoteBishop) :: (mkMove sq fwd FlagPromoteKnight) :: nil
          else (mkMove sq fwd FlagNormal) :: nil
        else nil in
        (* Double push *)
        let fwd2_ok := leb 16 sq in
        let fwd2 := sub sq 16 in
        let m2 := if andb (andb (eqb r start_rank) fwd_ok)
                          (andb (negb (bb_test occ fwd)) (andb fwd2_ok (negb (bb_test occ fwd2)))) then
          (mkMove sq fwd2 FlagDoublePawn) :: nil
        else nil in
        (* Captures *)
        let cap_left := if andb (leb (add f 1) 7) (leb 7 sq) then
          let to_sq := sub sq 7 in
          if bb_test enemies to_sq then
            if eqb (sq_rank to_sq) promo_rank then
              (mkMove sq to_sq FlagPromoteQueen) :: (mkMove sq to_sq FlagPromoteRook) ::
              (mkMove sq to_sq FlagPromoteBishop) :: (mkMove sq to_sq FlagPromoteKnight) :: nil
            else (mkMove sq to_sq FlagNormal) :: nil
          else if eqb to_sq ep then (mkMove sq to_sq FlagEnPassant) :: nil
          else nil
        else nil in
        let cap_right := if andb (leb 1 f) (leb 9 sq) then
          let to_sq := sub sq 9 in
          if bb_test enemies to_sq then
            if eqb (sq_rank to_sq) promo_rank then
              (mkMove sq to_sq FlagPromoteQueen) :: (mkMove sq to_sq FlagPromoteRook) ::
              (mkMove sq to_sq FlagPromoteBishop) :: (mkMove sq to_sq FlagPromoteKnight) :: nil
            else (mkMove sq to_sq FlagNormal) :: nil
          else if eqb to_sq ep then (mkMove sq to_sq FlagEnPassant) :: nil
          else nil
        else nil in
        m1 ++ m2 ++ cap_left ++ cap_right
      end in
    acc ++ moves
  ) pawn_sqs nil.

(** Generate piece moves (knight, bishop, rook, queen, king) *)
Definition gen_piece_moves (pos : Position) (pk : PieceKind) : list Move :=
  let us := side_to_move pos in
  let piece_bb := get_piece_bb pos us pk in
  let our_occ := color_pieces pos us in
  let blockers := all_pieces pos in
  let piece_sqs := bb_to_list piece_bb in
  List.fold_left (fun acc sq =>
    let attacks := match pk with
      | Knight => knight_attacks sq
      | Bishop => bishop_attacks sq blockers
      | Rook   => rook_attacks sq blockers
      | Queen  => queen_attacks sq blockers
      | King   => king_attacks sq
      | Pawn   => bb_empty  (* handled separately *)
      end in
    (* Remove squares occupied by own pieces *)
    let targets := bb_and attacks (bb_not our_occ) in
    acc ++ gen_moves_from_targets sq targets FlagNormal 65
  ) piece_sqs nil.

(** Generate castling moves *)
Definition gen_castling_moves (pos : Position) : list Move :=
  let us := side_to_move pos in
  let occ := all_pieces pos in
  let them := opp_color us in
  match us with
  | White =>
    let m1 := if andb (has_castle (castling pos) castle_wk)
                      (andb (negb (bb_test occ sq_f1))
                            (andb (negb (bb_test occ sq_g1))
                                  (andb (negb (sq_attacked pos sq_e1 them))
                                        (andb (negb (sq_attacked pos sq_f1 them))
                                              (negb (sq_attacked pos sq_g1 them))))))
              then (mkMove sq_e1 sq_g1 FlagCastleKing) :: nil
              else nil in
    let m2 := if andb (has_castle (castling pos) castle_wq)
                      (andb (negb (bb_test occ sq_d1))
                            (andb (negb (bb_test occ sq_c1))
                                  (andb (negb (bb_test occ sq_b1))
                                        (andb (negb (sq_attacked pos sq_e1 them))
                                              (andb (negb (sq_attacked pos sq_d1 them))
                                                    (negb (sq_attacked pos sq_c1 them)))))))
              then (mkMove sq_e1 sq_c1 FlagCastleQueen) :: nil
              else nil in
    m1 ++ m2
  | Black =>
    let m1 := if andb (has_castle (castling pos) castle_bk)
                      (andb (negb (bb_test occ sq_f8))
                            (andb (negb (bb_test occ sq_g8))
                                  (andb (negb (sq_attacked pos sq_e8 them))
                                        (andb (negb (sq_attacked pos sq_f8 them))
                                              (negb (sq_attacked pos sq_g8 them))))))
              then (mkMove sq_e8 sq_g8 FlagCastleKing) :: nil
              else nil in
    let m2 := if andb (has_castle (castling pos) castle_bq)
                      (andb (negb (bb_test occ sq_d8))
                            (andb (negb (bb_test occ sq_c8))
                                  (andb (negb (bb_test occ sq_b8))
                                        (andb (negb (sq_attacked pos sq_e8 them))
                                              (andb (negb (sq_attacked pos sq_d8 them))
                                                    (negb (sq_attacked pos sq_c8 them)))))))
              then (mkMove sq_e8 sq_c8 FlagCastleQueen) :: nil
              else nil in
    m1 ++ m2
  end.

(** Generate all pseudo-legal moves *)
Definition gen_pseudo_legal_moves (pos : Position) : list Move :=
  gen_pawn_moves pos ++
  gen_piece_moves pos Knight ++
  gen_piece_moves pos Bishop ++
  gen_piece_moves pos Rook ++
  gen_piece_moves pos Queen ++
  gen_piece_moves pos King ++
  gen_castling_moves pos.

(** A move is legal if after making it, the moving side's king is not in check *)
Definition is_legal (pos : Position) (m : Move) : bool :=
  let us := side_to_move pos in
  let new_pos := make_move pos m in
  negb (is_in_check new_pos us).

(** Generate all legal moves *)
Definition gen_legal_moves (pos : Position) : list Move :=
  List.filter (is_legal pos) (gen_pseudo_legal_moves pos).

(** Checkmate and stalemate detection *)
Definition is_checkmate (pos : Position) : bool :=
  andb (is_in_check pos (side_to_move pos))
       (match gen_legal_moves pos with nil => true | _ => false end).

Definition is_stalemate (pos : Position) : bool :=
  andb (negb (is_in_check pos (side_to_move pos)))
       (match gen_legal_moves pos with nil => true | _ => false end).

(** Capture detection *)
Definition is_capture_move (pos : Position) (m : Move) : bool :=
  orb (bb_test (color_pieces pos (opp_color (side_to_move pos))) (move_to m))
      (flag_eqb (move_flag m) FlagEnPassant).

(** Generate legal capture moves only.
    Optimization: filter to captures first (cheap), then check legality
    only on the captures (expensive). This avoids legality-checking
    all quiet moves when we only need captures. *)
Definition gen_capture_moves (pos : Position) : list Move :=
  let pseudo_caps := List.filter (fun m => is_capture_move pos m) (gen_pseudo_legal_moves pos) in
  List.filter (is_legal pos) pseudo_caps.
