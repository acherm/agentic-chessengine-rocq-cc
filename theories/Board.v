From Stdlib Require Import Uint63 List.
From ChessRocq Require Import Types Bitboard.
Import ListNotations.
Open Scope uint63_scope.

(** * Board representation with 12 piece bitboards + game state *)

Record Position := mkPosition {
  (** Piece bitboards -- one per (color, piece_kind) *)
  white_pawns   : Bitboard;
  white_knights : Bitboard;
  white_bishops : Bitboard;
  white_rooks   : Bitboard;
  white_queens  : Bitboard;
  white_king    : Bitboard;
  black_pawns   : Bitboard;
  black_knights : Bitboard;
  black_bishops : Bitboard;
  black_rooks   : Bitboard;
  black_queens  : Bitboard;
  black_king    : Bitboard;
  (** Game state *)
  side_to_move  : Color;
  castling      : CastlingRights;
  en_passant    : int;  (** 64 = no en passant, otherwise the target square *)
  halfmove      : int;
  fullmove      : int;
}.

(** Aggregate bitboards *)
Definition white_pieces (pos : Position) : Bitboard :=
  bb_or (bb_or (bb_or (white_pawns pos) (white_knights pos))
               (bb_or (white_bishops pos) (white_rooks pos)))
        (bb_or (white_queens pos) (white_king pos)).

Definition black_pieces (pos : Position) : Bitboard :=
  bb_or (bb_or (bb_or (black_pawns pos) (black_knights pos))
               (bb_or (black_bishops pos) (black_rooks pos)))
        (bb_or (black_queens pos) (black_king pos)).

Definition all_pieces (pos : Position) : Bitboard :=
  bb_or (white_pieces pos) (black_pieces pos).

Definition color_pieces (pos : Position) (c : Color) : Bitboard :=
  match c with
  | White => white_pieces pos
  | Black => black_pieces pos
  end.

(** Get the piece bitboard for a given color and kind *)
Definition get_piece_bb (pos : Position) (c : Color) (k : PieceKind) : Bitboard :=
  match c, k with
  | White, Pawn   => white_pawns pos
  | White, Knight => white_knights pos
  | White, Bishop => white_bishops pos
  | White, Rook   => white_rooks pos
  | White, Queen  => white_queens pos
  | White, King   => white_king pos
  | Black, Pawn   => black_pawns pos
  | Black, Knight => black_knights pos
  | Black, Bishop => black_bishops pos
  | Black, Rook   => black_rooks pos
  | Black, Queen  => black_queens pos
  | Black, King   => black_king pos
  end.

(** Set a piece bitboard *)
Definition set_piece_bb (pos : Position) (c : Color) (k : PieceKind) (bb : Bitboard) : Position :=
  match c, k with
  | White, Pawn   => mkPosition bb (white_knights pos) (white_bishops pos) (white_rooks pos) (white_queens pos) (white_king pos) (black_pawns pos) (black_knights pos) (black_bishops pos) (black_rooks pos) (black_queens pos) (black_king pos) (side_to_move pos) (castling pos) (en_passant pos) (halfmove pos) (fullmove pos)
  | White, Knight => mkPosition (white_pawns pos) bb (white_bishops pos) (white_rooks pos) (white_queens pos) (white_king pos) (black_pawns pos) (black_knights pos) (black_bishops pos) (black_rooks pos) (black_queens pos) (black_king pos) (side_to_move pos) (castling pos) (en_passant pos) (halfmove pos) (fullmove pos)
  | White, Bishop => mkPosition (white_pawns pos) (white_knights pos) bb (white_rooks pos) (white_queens pos) (white_king pos) (black_pawns pos) (black_knights pos) (black_bishops pos) (black_rooks pos) (black_queens pos) (black_king pos) (side_to_move pos) (castling pos) (en_passant pos) (halfmove pos) (fullmove pos)
  | White, Rook   => mkPosition (white_pawns pos) (white_knights pos) (white_bishops pos) bb (white_queens pos) (white_king pos) (black_pawns pos) (black_knights pos) (black_bishops pos) (black_rooks pos) (black_queens pos) (black_king pos) (side_to_move pos) (castling pos) (en_passant pos) (halfmove pos) (fullmove pos)
  | White, Queen  => mkPosition (white_pawns pos) (white_knights pos) (white_bishops pos) (white_rooks pos) bb (white_king pos) (black_pawns pos) (black_knights pos) (black_bishops pos) (black_rooks pos) (black_queens pos) (black_king pos) (side_to_move pos) (castling pos) (en_passant pos) (halfmove pos) (fullmove pos)
  | White, King   => mkPosition (white_pawns pos) (white_knights pos) (white_bishops pos) (white_rooks pos) (white_queens pos) bb (black_pawns pos) (black_knights pos) (black_bishops pos) (black_rooks pos) (black_queens pos) (black_king pos) (side_to_move pos) (castling pos) (en_passant pos) (halfmove pos) (fullmove pos)
  | Black, Pawn   => mkPosition (white_pawns pos) (white_knights pos) (white_bishops pos) (white_rooks pos) (white_queens pos) (white_king pos) bb (black_knights pos) (black_bishops pos) (black_rooks pos) (black_queens pos) (black_king pos) (side_to_move pos) (castling pos) (en_passant pos) (halfmove pos) (fullmove pos)
  | Black, Knight => mkPosition (white_pawns pos) (white_knights pos) (white_bishops pos) (white_rooks pos) (white_queens pos) (white_king pos) (black_pawns pos) bb (black_bishops pos) (black_rooks pos) (black_queens pos) (black_king pos) (side_to_move pos) (castling pos) (en_passant pos) (halfmove pos) (fullmove pos)
  | Black, Bishop => mkPosition (white_pawns pos) (white_knights pos) (white_bishops pos) (white_rooks pos) (white_queens pos) (white_king pos) (black_pawns pos) (black_knights pos) bb (black_rooks pos) (black_queens pos) (black_king pos) (side_to_move pos) (castling pos) (en_passant pos) (halfmove pos) (fullmove pos)
  | Black, Rook   => mkPosition (white_pawns pos) (white_knights pos) (white_bishops pos) (white_rooks pos) (white_queens pos) (white_king pos) (black_pawns pos) (black_knights pos) (black_bishops pos) bb (black_queens pos) (black_king pos) (side_to_move pos) (castling pos) (en_passant pos) (halfmove pos) (fullmove pos)
  | Black, Queen  => mkPosition (white_pawns pos) (white_knights pos) (white_bishops pos) (white_rooks pos) (white_queens pos) (white_king pos) (black_pawns pos) (black_knights pos) (black_bishops pos) (black_rooks pos) bb (black_king pos) (side_to_move pos) (castling pos) (en_passant pos) (halfmove pos) (fullmove pos)
  | Black, King   => mkPosition (white_pawns pos) (white_knights pos) (white_bishops pos) (white_rooks pos) (white_queens pos) (white_king pos) (black_pawns pos) (black_knights pos) (black_bishops pos) (black_rooks pos) (black_queens pos) bb (side_to_move pos) (castling pos) (en_passant pos) (halfmove pos) (fullmove pos)
  end.

(** Find what piece is at a given square. Returns None if empty. *)
Definition piece_at (pos : Position) (sq : Square) : option Piece :=
  if bb_test (white_pawns pos) sq then Some (mkPiece White Pawn)
  else if bb_test (white_knights pos) sq then Some (mkPiece White Knight)
  else if bb_test (white_bishops pos) sq then Some (mkPiece White Bishop)
  else if bb_test (white_rooks pos) sq then Some (mkPiece White Rook)
  else if bb_test (white_queens pos) sq then Some (mkPiece White Queen)
  else if bb_test (white_king pos) sq then Some (mkPiece White King)
  else if bb_test (black_pawns pos) sq then Some (mkPiece Black Pawn)
  else if bb_test (black_knights pos) sq then Some (mkPiece Black Knight)
  else if bb_test (black_bishops pos) sq then Some (mkPiece Black Bishop)
  else if bb_test (black_rooks pos) sq then Some (mkPiece Black Rook)
  else if bb_test (black_queens pos) sq then Some (mkPiece Black Queen)
  else if bb_test (black_king pos) sq then Some (mkPiece Black King)
  else None.

(** Place a piece on a square *)
Definition place_piece (pos : Position) (c : Color) (k : PieceKind) (sq : Square) : Position :=
  let bb := get_piece_bb pos c k in
  set_piece_bb pos c k (bb_set bb sq).

(** Remove a piece from a square *)
Definition remove_piece_at (pos : Position) (c : Color) (k : PieceKind) (sq : Square) : Position :=
  let bb := get_piece_bb pos c k in
  set_piece_bb pos c k (bb_clear bb sq).

(** Remove whatever piece is on a square *)
Definition clear_square (pos : Position) (sq : Square) : Position :=
  match piece_at pos sq with
  | Some (mkPiece c k) => remove_piece_at pos c k sq
  | None => pos
  end.

(** Set game state fields *)
Definition set_side (pos : Position) (c : Color) : Position :=
  mkPosition (white_pawns pos) (white_knights pos) (white_bishops pos) (white_rooks pos) (white_queens pos) (white_king pos) (black_pawns pos) (black_knights pos) (black_bishops pos) (black_rooks pos) (black_queens pos) (black_king pos) c (castling pos) (en_passant pos) (halfmove pos) (fullmove pos).

Definition set_castling (pos : Position) (cr : CastlingRights) : Position :=
  mkPosition (white_pawns pos) (white_knights pos) (white_bishops pos) (white_rooks pos) (white_queens pos) (white_king pos) (black_pawns pos) (black_knights pos) (black_bishops pos) (black_rooks pos) (black_queens pos) (black_king pos) (side_to_move pos) cr (en_passant pos) (halfmove pos) (fullmove pos).

Definition set_en_passant (pos : Position) (ep : int) : Position :=
  mkPosition (white_pawns pos) (white_knights pos) (white_bishops pos) (white_rooks pos) (white_queens pos) (white_king pos) (black_pawns pos) (black_knights pos) (black_bishops pos) (black_rooks pos) (black_queens pos) (black_king pos) (side_to_move pos) (castling pos) ep (halfmove pos) (fullmove pos).

Definition set_halfmove (pos : Position) (hm : int) : Position :=
  mkPosition (white_pawns pos) (white_knights pos) (white_bishops pos) (white_rooks pos) (white_queens pos) (white_king pos) (black_pawns pos) (black_knights pos) (black_bishops pos) (black_rooks pos) (black_queens pos) (black_king pos) (side_to_move pos) (castling pos) (en_passant pos) hm (fullmove pos).

Definition set_fullmove (pos : Position) (fm : int) : Position :=
  mkPosition (white_pawns pos) (white_knights pos) (white_bishops pos) (white_rooks pos) (white_queens pos) (white_king pos) (black_pawns pos) (black_knights pos) (black_bishops pos) (black_rooks pos) (black_queens pos) (black_king pos) (side_to_move pos) (castling pos) (en_passant pos) (halfmove pos) fm.

(** Starting position *)
Definition rank2_bb : Bitboard := mkBB 65280 0.          (* bits 8..15 *)
Definition rank7_bb : Bitboard := mkBB 71776119061217280 0. (* bits 48..55 *)

Definition start_position : Position :=
  mkPosition
    (mkBB 65280 0)               (* white pawns: a2-h2 *)
    (mkBB 66 0)                  (* white knights: b1, g1 *)
    (mkBB 36 0)                  (* white bishops: c1, f1 *)
    (mkBB 129 0)                 (* white rooks: a1, h1 *)
    (mkBB 8 0)                   (* white queen: d1 *)
    (mkBB 16 0)                  (* white king: e1 *)
    (mkBB 71776119061217280 0)   (* black pawns: a7-h7 *)
    (mkBB 4755801206503243776 0) (* black knights: b8, g8 *)
    (mkBB 2594073385365405696 0) (* black bishops: c8, f8 *)
    (mkBB 72057594037927936 1)    (* black rooks: a8(sq56), h8(sq63) *)
    (mkBB 576460752303423488 0)  (* black queen: d8 *)
    (mkBB 1152921504606846976 0) (* black king: e8 *)
    White                        (* white to move *)
    castle_all                   (* all castling rights *)
    64                           (* no en passant *)
    0                            (* halfmove clock *)
    1.                           (* fullmove number *)
