From Stdlib Require Import Uint63 List.
From ChessRocq Require Import Types Bitboard Board MoveGen.
Import ListNotations.
Open Scope uint63_scope.

(** * Evaluation function *)

(** We use offset representation: actual_score + 10000.
    This keeps everything as unsigned Uint63 integers.
    10000 = drawn/zero, >10000 = winning, <10000 = losing *)

Definition score_offset : int := 10000.
Definition score_zero : int := 10000.
Definition score_mate : int := 19000. (* offset + 9000 *)
Definition score_mated : int := 1000.  (* offset - 9000 *)

(** Material values in centipawns *)
Definition val_pawn : int := 100.
Definition val_knight : int := 320.
Definition val_bishop : int := 330.
Definition val_rook : int := 500.
Definition val_queen : int := 900.

Definition piece_value (pk : PieceKind) : int :=
  match pk with
  | Pawn => val_pawn
  | Knight => val_knight
  | Bishop => val_bishop
  | Rook => val_rook
  | Queen => val_queen
  | King => 0
  end.

(** Piece-square tables (from White's perspective, middlegame)
    Indexed by square 0..63. Values are offset by 50 so they're positive.
    Actual bonus = table_value - 50 *)
Definition pst_offset : int := 50.

(** Pawn PST *)
Definition pawn_pst (sq : Square) : int :=
  let r := sq_rank sq in
  let f := sq_file sq in
  (* Pawns on center and advanced ranks are better *)
  let rank_bonus := mul r 3 in
  let center_bonus := if andb (leb 2 f) (leb f 5) then
    if andb (leb 3 r) (leb r 4) then 20
    else 5
  else 0 in
  add (add pst_offset rank_bonus) center_bonus.

(** Knight PST *)
Definition knight_pst (sq : Square) : int :=
  let r := sq_rank sq in
  let f := sq_file sq in
  (* Knights prefer center *)
  let edge_penalty :=
    if orb (eqb f 0) (orb (eqb f 7) (orb (eqb r 0) (eqb r 7))) then 15
    else 0 in
  let center_bonus :=
    if andb (leb 2 f) (andb (leb f 5) (andb (leb 2 r) (leb r 5))) then 15
    else 0 in
  add (sub (add pst_offset center_bonus) edge_penalty) 0.

(** Bishop PST *)
Definition bishop_pst (sq : Square) : int :=
  let r := sq_rank sq in
  let f := sq_file sq in
  let center_bonus :=
    if andb (leb 1 f) (andb (leb f 6) (andb (leb 1 r) (leb r 6))) then 10
    else 0 in
  add pst_offset center_bonus.

(** Rook PST *)
Definition rook_pst (sq : Square) : int :=
  let r := sq_rank sq in
  (* Rooks on 7th rank *)
  let seventh := if eqb r 6 then 15 else 0 in
  add pst_offset seventh.

(** Queen PST - fairly flat *)
Definition queen_pst (sq : Square) : int := pst_offset.

(** King PST (middlegame - prefer safety) *)
Definition king_pst (sq : Square) : int :=
  let r := sq_rank sq in
  let f := sq_file sq in
  (* King prefers back rank corners *)
  let back_bonus := if eqb r 0 then 20 else 0 in
  let castle_bonus := if orb (leb f 2) (leb 5 f) then 10 else 0 in
  let center_penalty := if andb (leb 2 f) (andb (leb f 5) (leb 2 r)) then 20 else 0 in
  sub (add (add pst_offset back_bonus) castle_bonus) center_penalty.

Definition get_pst (pk : PieceKind) (sq : Square) : int :=
  match pk with
  | Pawn => pawn_pst sq
  | Knight => knight_pst sq
  | Bishop => bishop_pst sq
  | Rook => rook_pst sq
  | Queen => queen_pst sq
  | King => king_pst sq
  end.

(** Mirror a square vertically for Black's PST *)
Definition mirror_sq (sq : Square) : Square :=
  Uint63.lxor sq 56. (* flip rank: xor with 111000 = 56 *)

(** Evaluate material + PST for one side *)
Definition eval_side (pos : Position) (c : Color) : int :=
  let eval_piece (pk : PieceKind) : int :=
    let bb := get_piece_bb pos c pk in
    let sqs := bb_to_list bb in
    List.fold_left (fun acc sq =>
      let pst_sq := match c with White => sq | Black => mirror_sq sq end in
      let v := add (piece_value pk) (sub (get_pst pk pst_sq) pst_offset) in
      add acc v
    ) sqs 0
  in
  let s := eval_piece Pawn in
  let s := add s (eval_piece Knight) in
  let s := add s (eval_piece Bishop) in
  let s := add s (eval_piece Rook) in
  let s := add s (eval_piece Queen) in
  let s := add s (eval_piece King) in
  (* Bishop pair bonus *)
  let s := if leb 2 (bb_popcount (get_piece_bb pos c Bishop)) then add s 30 else s in
  s.

(** Evaluate position relative to side to move.
    Returns score in offset representation. *)
Definition evaluate (pos : Position) : int :=
  let w := eval_side pos White in
  let b := eval_side pos Black in
  match side_to_move pos with
  | White => add score_offset (sub w b)
  | Black => add score_offset (sub b w)
  end.
