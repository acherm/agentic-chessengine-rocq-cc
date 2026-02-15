From Stdlib Require Import Uint63 List.
From ChessRocq Require Import Types Bitboard.
Import ListNotations.
Open Scope uint63_scope.

(** * Attack generation for all piece types *)

(** Helper: add square to bitboard if in bounds (0..63) *)
Definition maybe_add (bb : Bitboard) (sq_val : int) : Bitboard :=
  if leb sq_val 63 then bb_set bb sq_val
  else bb.

(** Safe square addition with file/rank bounds checking *)
Definition add_attack (bb : Bitboard) (f r : int) : Bitboard :=
  if andb (leb f 7) (leb r 7) then
    bb_set bb (square_of_fr f r)
  else bb.

(** ** Knight attacks *)
Definition knight_attacks (sq : Square) : Bitboard :=
  let f := sq_file sq in
  let r := sq_rank sq in
  let bb := bb_empty in
  (* All 8 knight moves with bounds checking *)
  let bb := if andb (leb (add f 1) 7) (leb (add r 2) 7) then bb_set bb (square_of_fr (add f 1) (add r 2)) else bb in
  let bb := if andb (leb (add f 2) 7) (leb (add r 1) 7) then bb_set bb (square_of_fr (add f 2) (add r 1)) else bb in
  let bb := if andb (leb (add f 2) 7) (andb (leb 1 r) (leb (sub r 1) 7)) then bb_set bb (square_of_fr (add f 2) (sub r 1)) else bb in
  let bb := if andb (leb (add f 1) 7) (andb (leb 2 r) (leb (sub r 2) 7)) then bb_set bb (square_of_fr (add f 1) (sub r 2)) else bb in
  let bb := if andb (andb (leb 1 f) (leb (sub f 1) 7)) (andb (leb 2 r) (leb (sub r 2) 7)) then bb_set bb (square_of_fr (sub f 1) (sub r 2)) else bb in
  let bb := if andb (andb (leb 2 f) (leb (sub f 2) 7)) (andb (leb 1 r) (leb (sub r 1) 7)) then bb_set bb (square_of_fr (sub f 2) (sub r 1)) else bb in
  let bb := if andb (andb (leb 2 f) (leb (sub f 2) 7)) (leb (add r 1) 7) then bb_set bb (square_of_fr (sub f 2) (add r 1)) else bb in
  let bb := if andb (andb (leb 1 f) (leb (sub f 1) 7)) (leb (add r 2) 7) then bb_set bb (square_of_fr (sub f 1) (add r 2)) else bb in
  bb.

(** ** King attacks *)
Definition king_attacks (sq : Square) : Bitboard :=
  let f := sq_file sq in
  let r := sq_rank sq in
  let bb := bb_empty in
  let bb := if leb (add r 1) 7 then bb_set bb (square_of_fr f (add r 1)) else bb in
  let bb := if andb (leb 1 r) (leb (sub r 1) 7) then bb_set bb (square_of_fr f (sub r 1)) else bb in
  let bb := if leb (add f 1) 7 then bb_set bb (square_of_fr (add f 1) r) else bb in
  let bb := if andb (leb 1 f) (leb (sub f 1) 7) then bb_set bb (square_of_fr (sub f 1) r) else bb in
  let bb := if andb (leb (add f 1) 7) (leb (add r 1) 7) then bb_set bb (square_of_fr (add f 1) (add r 1)) else bb in
  let bb := if andb (leb (add f 1) 7) (andb (leb 1 r) (leb (sub r 1) 7)) then bb_set bb (square_of_fr (add f 1) (sub r 1)) else bb in
  let bb := if andb (andb (leb 1 f) (leb (sub f 1) 7)) (leb (add r 1) 7) then bb_set bb (square_of_fr (sub f 1) (add r 1)) else bb in
  let bb := if andb (andb (leb 1 f) (leb (sub f 1) 7)) (andb (leb 1 r) (leb (sub r 1) 7)) then bb_set bb (square_of_fr (sub f 1) (sub r 1)) else bb in
  bb.

(** ** Pawn attacks (capture squares only) *)
Definition pawn_attacks (c : Color) (sq : Square) : Bitboard :=
  let f := sq_file sq in
  let r := sq_rank sq in
  let bb := bb_empty in
  match c with
  | White =>
    let bb := if andb (leb (add f 1) 7) (leb (add r 1) 7) then bb_set bb (square_of_fr (add f 1) (add r 1)) else bb in
    let bb := if andb (andb (leb 1 f) (leb (sub f 1) 7)) (leb (add r 1) 7) then bb_set bb (square_of_fr (sub f 1) (add r 1)) else bb in
    bb
  | Black =>
    let bb := if andb (leb (add f 1) 7) (andb (leb 1 r) (leb (sub r 1) 7)) then bb_set bb (square_of_fr (add f 1) (sub r 1)) else bb in
    let bb := if andb (andb (leb 1 f) (leb (sub f 1) 7)) (andb (leb 1 r) (leb (sub r 1) 7)) then bb_set bb (square_of_fr (sub f 1) (sub r 1)) else bb in
    bb
  end.

(** ** Sliding piece attacks using ray traversal with fuel *)

(** Direction: file delta and rank delta *)
Record Direction := mkDir { d_file : int; d_rank : int; d_neg_file : bool; d_neg_rank : bool }.

(** Step in a direction. Since Uint63 is unsigned, we handle subtraction separately. *)
Definition step_file (f : int) (d : Direction) : int :=
  if d_neg_file d then sub f (d_file d)
  else add f (d_file d).

Definition step_rank (r : int) (d : Direction) : int :=
  if d_neg_rank d then sub r (d_rank d)
  else add r (d_rank d).

(** Check if file/rank are valid after stepping *)
Definition valid_step_file (f : int) (d : Direction) : bool :=
  if d_neg_file d then leb (d_file d) f
  else leb (add f (d_file d)) 7.

Definition valid_step_rank (r : int) (d : Direction) : bool :=
  if d_neg_rank d then leb (d_rank d) r
  else leb (add r (d_rank d)) 7.

(** Ray: walk in direction until blocked or off-board *)
Fixpoint ray_attacks_aux (f r : int) (d : Direction) (blockers : Bitboard) (fuel : nat) : Bitboard :=
  match fuel with
  | O => bb_empty
  | S fuel' =>
    if andb (valid_step_file f d) (valid_step_rank r d) then
      let nf := step_file f d in
      let nr := step_rank r d in
      let sq := square_of_fr nf nr in
      let bb := bb_singleton sq in
      if bb_test blockers sq then bb  (* hit a blocker, include it but stop *)
      else bb_or bb (ray_attacks_aux nf nr d blockers fuel')
    else bb_empty
  end.

Definition ray_attacks (sq : Square) (d : Direction) (blockers : Bitboard) : Bitboard :=
  ray_attacks_aux (sq_file sq) (sq_rank sq) d blockers 7.

(** Direction constants *)
Definition dir_n  := mkDir 0 1 false false.
Definition dir_s  := mkDir 0 1 false true.
Definition dir_e  := mkDir 1 0 false false.
Definition dir_w  := mkDir 1 0 true false.
Definition dir_ne := mkDir 1 1 false false.
Definition dir_nw := mkDir 1 1 true false.
Definition dir_se := mkDir 1 1 false true.
Definition dir_sw := mkDir 1 1 true true.

(** Bishop attacks = diagonal rays *)
Definition bishop_attacks (sq : Square) (blockers : Bitboard) : Bitboard :=
  bb_or (bb_or (ray_attacks sq dir_ne blockers) (ray_attacks sq dir_nw blockers))
        (bb_or (ray_attacks sq dir_se blockers) (ray_attacks sq dir_sw blockers)).

(** Rook attacks = orthogonal rays *)
Definition rook_attacks (sq : Square) (blockers : Bitboard) : Bitboard :=
  bb_or (bb_or (ray_attacks sq dir_n blockers) (ray_attacks sq dir_s blockers))
        (bb_or (ray_attacks sq dir_e blockers) (ray_attacks sq dir_w blockers)).

(** Queen attacks = bishop + rook *)
Definition queen_attacks (sq : Square) (blockers : Bitboard) : Bitboard :=
  bb_or (bishop_attacks sq blockers) (rook_attacks sq blockers).

(** Is a square attacked by the given color? *)
Definition is_square_attacked_by (pos_white_pawns pos_black_pawns
  pos_white_knights pos_black_knights
  pos_white_bishops pos_black_bishops
  pos_white_rooks pos_black_rooks
  pos_white_queens pos_black_queens
  pos_white_king pos_black_king : Bitboard) (blockers : Bitboard) (sq : Square) (by_color : Color) : bool :=
  let pawns := match by_color with White => pos_white_pawns | Black => pos_black_pawns end in
  let knights := match by_color with White => pos_white_knights | Black => pos_black_knights end in
  let bishops := match by_color with White => pos_white_bishops | Black => pos_black_bishops end in
  let rooks := match by_color with White => pos_white_rooks | Black => pos_black_rooks end in
  let queens := match by_color with White => pos_white_queens | Black => pos_black_queens end in
  let king := match by_color with White => pos_white_king | Black => pos_black_king end in
  (* Check pawn attacks: if sq is attacked by a pawn, then from sq looking at
     opp_color pawn capture directions, we should see a pawn *)
  let pawn_atk := pawn_attacks (opp_color by_color) sq in
  if bb_non_empty (bb_and pawn_atk pawns) then true
  else if bb_non_empty (bb_and (knight_attacks sq) knights) then true
  else if bb_non_empty (bb_and (bishop_attacks sq blockers) bishops) then true
  else if bb_non_empty (bb_and (rook_attacks sq blockers) rooks) then true
  else if bb_non_empty (bb_and (queen_attacks sq blockers) queens) then true
  else if bb_non_empty (bb_and (king_attacks sq) king) then true
  else false.
