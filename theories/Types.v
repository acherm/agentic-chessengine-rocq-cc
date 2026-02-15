From Stdlib Require Import Uint63 List.
Import ListNotations.
Open Scope uint63_scope.

(** * Chess Types *)

Inductive Color : Type :=
  | White : Color
  | Black : Color.

Definition opp_color (c : Color) : Color :=
  match c with White => Black | Black => White end.

Definition color_eqb (c1 c2 : Color) : bool :=
  match c1, c2 with
  | White, White => true
  | Black, Black => true
  | _, _ => false
  end.

Inductive PieceKind : Type :=
  | Pawn : PieceKind
  | Knight : PieceKind
  | Bishop : PieceKind
  | Rook : PieceKind
  | Queen : PieceKind
  | King : PieceKind.

Definition piecekind_eqb (p1 p2 : PieceKind) : bool :=
  match p1, p2 with
  | Pawn, Pawn | Knight, Knight | Bishop, Bishop
  | Rook, Rook | Queen, Queen | King, King => true
  | _, _ => false
  end.

Record Piece : Type := mkPiece {
  piece_color : Color;
  piece_kind  : PieceKind;
}.

Definition Square := int.

Definition sq_file (sq : Square) : int := Uint63.land sq 7.
Definition sq_rank (sq : Square) : int := Uint63.lsr sq 3.

Definition square_of_fr (f r : int) : Square :=
  Uint63.lor (Uint63.lsl r 3) f.

Definition sq_eqb (s1 s2 : Square) : bool := eqb s1 s2.

Definition sq_a1 : Square := 0.
Definition sq_b1 : Square := 1.
Definition sq_c1 : Square := 2.
Definition sq_d1 : Square := 3.
Definition sq_e1 : Square := 4.
Definition sq_f1 : Square := 5.
Definition sq_g1 : Square := 6.
Definition sq_h1 : Square := 7.
Definition sq_a8 : Square := 56.
Definition sq_b8 : Square := 57.
Definition sq_c8 : Square := 58.
Definition sq_d8 : Square := 59.
Definition sq_e8 : Square := 60.
Definition sq_f8 : Square := 61.
Definition sq_g8 : Square := 62.
Definition sq_h8 : Square := 63.

Definition CastlingRights := int.

Definition castle_wk : int := 1.
Definition castle_wq : int := 2.
Definition castle_bk : int := 4.
Definition castle_bq : int := 8.
Definition castle_all : int := 15.
Definition castle_none : int := 0.

Definition has_castle (cr : CastlingRights) (mask : int) : bool :=
  negb (eqb (Uint63.land cr mask) 0).

Definition remove_castle (cr : CastlingRights) (mask : int) : CastlingRights :=
  Uint63.land cr (Uint63.lxor mask max_int).

Inductive MoveFlag : Type :=
  | FlagNormal    : MoveFlag
  | FlagDoublePawn : MoveFlag
  | FlagEnPassant  : MoveFlag
  | FlagCastleKing : MoveFlag
  | FlagCastleQueen : MoveFlag
  | FlagPromoteKnight : MoveFlag
  | FlagPromoteBishop : MoveFlag
  | FlagPromoteRook   : MoveFlag
  | FlagPromoteQueen  : MoveFlag.

Definition flag_eqb (f1 f2 : MoveFlag) : bool :=
  match f1, f2 with
  | FlagNormal, FlagNormal => true
  | FlagDoublePawn, FlagDoublePawn => true
  | FlagEnPassant, FlagEnPassant => true
  | FlagCastleKing, FlagCastleKing => true
  | FlagCastleQueen, FlagCastleQueen => true
  | FlagPromoteKnight, FlagPromoteKnight => true
  | FlagPromoteBishop, FlagPromoteBishop => true
  | FlagPromoteRook, FlagPromoteRook => true
  | FlagPromoteQueen, FlagPromoteQueen => true
  | _, _ => false
  end.

Definition is_promotion (f : MoveFlag) : bool :=
  match f with
  | FlagPromoteKnight | FlagPromoteBishop | FlagPromoteRook | FlagPromoteQueen => true
  | _ => false
  end.

Definition promotion_piece (f : MoveFlag) : PieceKind :=
  match f with
  | FlagPromoteKnight => Knight
  | FlagPromoteBishop => Bishop
  | FlagPromoteRook => Rook
  | _ => Queen
  end.

Record Move : Type := mkMove {
  move_from : Square;
  move_to   : Square;
  move_flag : MoveFlag;
}.

Definition move_eqb (m1 m2 : Move) : bool :=
  andb (andb (sq_eqb (move_from m1) (move_from m2))
             (sq_eqb (move_to m1) (move_to m2)))
       (flag_eqb (move_flag m1) (move_flag m2)).

Definition no_move : Move := mkMove 0 0 FlagNormal.
