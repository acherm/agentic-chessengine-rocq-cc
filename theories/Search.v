From Stdlib Require Import Uint63 List.
From ChessRocq Require Import Types Bitboard Board MoveGen Eval.
Import ListNotations.
Open Scope uint63_scope.

(** * Search: Negamax with Alpha-Beta pruning *)

Definition negate_score (s : int) : int := sub 20000 s.

(** Alpha-beta search with depth:nat for termination.
    The move iteration is done via a nested fixpoint on fuel. *)
Fixpoint alpha_beta (pos : Position) (depth : nat) (alpha beta : int) {struct depth} : int :=
  match depth with
  | O => evaluate pos
  | S depth' =>
    let moves := gen_legal_moves pos in
    match moves with
    | nil =>
      if is_in_check pos (side_to_move pos) then score_mated
      else score_zero
    | _ =>
      let fix go (mvs : list Move) (a : int) (fuel : nat) {struct fuel} : int :=
        match fuel with
        | O => a
        | S fuel' =>
          match mvs with
          | nil => a
          | m :: rest =>
            let new_pos := make_move pos m in
            let score := negate_score (alpha_beta new_pos depth' (negate_score beta) (negate_score a)) in
            if leb beta score then score
            else
              let na := if ltb a score then score else a in
              go rest na fuel'
          end
        end
      in go moves alpha 256%nat
    end
  end.

(** Find the best move at given depth *)
Definition find_best_move (pos : Position) (depth : nat) : option Move :=
  let moves := gen_legal_moves pos in
  let d := match depth with O => O | S d' => d' end in
  let fix go (mvs : list Move) (a : int) (best : option Move) (fuel : nat) : option Move :=
    match fuel with
    | O => best
    | S fuel' =>
      match mvs with
      | nil => best
      | m :: rest =>
        let new_pos := make_move pos m in
        let score := negate_score (alpha_beta new_pos d (negate_score 19999) (negate_score a)) in
        if ltb a score then
          if leb 19999 score then Some m
          else go rest score (Some m) fuel'
        else go rest a best fuel'
      end
    end
  in go moves 1 None 256%nat.
