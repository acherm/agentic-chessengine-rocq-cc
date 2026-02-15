From Stdlib Require Import Uint63 List.
From ChessRocq Require Import Types.
Import ListNotations.
Open Scope uint63_scope.

(** * Bitboard representation using two 63-bit words.
    lo: bits 0..62 represent squares 0..62
    hi: bit 0 represents square 63 *)

Record Bitboard := mkBB {
  lo : int;
  hi : int;
}.

Definition bb_empty : Bitboard := mkBB 0 0.
Definition bb_full : Bitboard := mkBB max_int 1.

Definition bb_and (a b : Bitboard) : Bitboard :=
  mkBB (Uint63.land (lo a) (lo b)) (Uint63.land (hi a) (hi b)).

Definition bb_or (a b : Bitboard) : Bitboard :=
  mkBB (Uint63.lor (lo a) (lo b)) (Uint63.lor (hi a) (hi b)).

Definition bb_xor (a b : Bitboard) : Bitboard :=
  mkBB (Uint63.lxor (lo a) (lo b)) (Uint63.lxor (hi a) (hi b)).

Definition bb_not (a : Bitboard) : Bitboard :=
  mkBB (Uint63.lxor (lo a) max_int)
       (Uint63.land (Uint63.lxor (hi a) 1) 1).

Definition bb_test (bb : Bitboard) (sq : Square) : bool :=
  if ltb sq 63 then
    negb (eqb (Uint63.land (lo bb) (Uint63.lsl 1 sq)) 0)
  else
    negb (eqb (Uint63.land (hi bb) 1) 0).

Definition bb_set (bb : Bitboard) (sq : Square) : Bitboard :=
  if ltb sq 63 then
    mkBB (Uint63.lor (lo bb) (Uint63.lsl 1 sq)) (hi bb)
  else
    mkBB (lo bb) (Uint63.lor (hi bb) 1).

Definition bb_clear (bb : Bitboard) (sq : Square) : Bitboard :=
  if ltb sq 63 then
    mkBB (Uint63.land (lo bb) (Uint63.lxor (Uint63.lsl 1 sq) max_int)) (hi bb)
  else
    mkBB (lo bb) (Uint63.land (hi bb) 0).

Definition bb_singleton (sq : Square) : Bitboard :=
  bb_set bb_empty sq.

Definition bb_is_empty (bb : Bitboard) : bool :=
  andb (eqb (lo bb) 0) (eqb (hi bb) 0).

Definition bb_non_empty (bb : Bitboard) : bool :=
  negb (bb_is_empty bb).

Definition bb_lsb (bb : Bitboard) : Square :=
  if negb (eqb (lo bb) 0) then
    tail0 (lo bb)
  else if negb (eqb (hi bb) 0) then
    63
  else
    64.

Definition bb_pop_lsb (bb : Bitboard) : Bitboard :=
  if negb (eqb (lo bb) 0) then
    let bit := tail0 (lo bb) in
    mkBB (Uint63.land (lo bb) (Uint63.lxor (Uint63.lsl 1 bit) max_int)) (hi bb)
  else if negb (eqb (hi bb) 0) then
    mkBB 0 0
  else
    bb.

(** Population count using Kernighan's method *)
Fixpoint popcount_loop (x : int) (count : int) (fuel : nat) : int :=
  match fuel with
  | O => count
  | S fuel' =>
    if eqb x 0 then count
    else popcount_loop (Uint63.land x (sub x 1)) (add count 1) fuel'
  end.

Definition popcount63 (x : int) : int := popcount_loop x 0 63.

Definition bb_popcount (bb : Bitboard) : int :=
  add (popcount63 (lo bb)) (popcount63 (hi bb)).

(** Extract list of set squares *)
Fixpoint bb_to_list_aux (bb : Bitboard) (fuel : nat) : list Square :=
  match fuel with
  | O => nil
  | S fuel' =>
    if bb_is_empty bb then nil
    else
      let sq := bb_lsb bb in
      cons sq (bb_to_list_aux (bb_pop_lsb bb) fuel')
  end.

Definition bb_to_list (bb : Bitboard) : list Square :=
  bb_to_list_aux bb 65.

(** Fold over set bits *)
Fixpoint bb_fold {A : Type} (f : A -> Square -> A) (acc : A) (bb : Bitboard) (fuel : nat) : A :=
  match fuel with
  | O => acc
  | S fuel' =>
    if bb_is_empty bb then acc
    else
      let sq := bb_lsb bb in
      bb_fold f (f acc sq) (bb_pop_lsb bb) fuel'
  end.
