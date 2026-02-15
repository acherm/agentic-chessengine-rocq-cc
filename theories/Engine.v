From Stdlib Require Import Uint63 List.
From ChessRocq Require Import Types Bitboard Board MoveGen Eval Search.
Import ListNotations.
Open Scope uint63_scope.

(** * Engine top-level interface *)

(** Find the best move for the current position at the given search depth *)
Definition engine_move (pos : Position) (depth : nat) : option Move :=
  find_best_move pos depth.
