From Stdlib Require Import Uint63 List.
From ChessRocq Require Import Types Bitboard Board MoveGen Eval.
Import ListNotations.
Open Scope uint63_scope.

(** * Search: Negamax with Alpha-Beta pruning and Quiescence search *)

Definition negate_score (s : int) : int := sub 20000 s.

(** ** Move ordering: captures and promotions before quiet moves *)

Definition is_tactical_move (pos : Position) (m : Move) : bool :=
  orb (is_capture_move pos m) (is_promotion (move_flag m)).

Definition order_moves (pos : Position) (moves : list Move) : list Move :=
  let tac := List.filter (fun m => is_tactical_move pos m) moves in
  let quiet := List.filter (fun m => negb (is_tactical_move pos m)) moves in
  tac ++ quiet.

(** ** Quiescence search with delta pruning.
    Delta pruning: if stand_pat + biggest possible gain (queen=900)
    is still below alpha, skip capture search entirely. *)
Definition delta_margin : int := 1000. (* slightly above queen value *)

Fixpoint quiesce (pos : Position) (alpha beta : int) (qdepth : nat) : int :=
  match qdepth with
  | O => evaluate pos
  | S qdepth' =>
    let stand_pat := evaluate pos in
    if leb beta stand_pat then stand_pat
    else
      (* Delta pruning: if even capturing a queen can't raise us to alpha, give up *)
      if ltb (add stand_pat delta_margin) alpha then stand_pat
      else
        let a := if ltb alpha stand_pat then stand_pat else alpha in
        let captures := gen_capture_moves pos in
        let fix go (mvs : list Move) (cur_a : int) (fuel : nat) : int :=
          match fuel with
          | O => cur_a
          | S fuel' =>
            match mvs with
            | nil => cur_a
            | m :: rest =>
              let new_pos := make_move pos m in
              let score := negate_score (quiesce new_pos (negate_score beta) (negate_score cur_a) qdepth') in
              if leb beta score then score
              else
                let na := if ltb cur_a score then score else cur_a in
                go rest na fuel'
            end
          end
        in go captures a 256%nat
  end.

(** ** Alpha-beta search with quiescence at leaf nodes *)
Fixpoint alpha_beta (pos : Position) (depth : nat) (alpha beta : int) {struct depth} : int :=
  match depth with
  | O => quiesce pos alpha beta 8%nat
  | S depth' =>
    let moves := order_moves pos (gen_legal_moves pos) in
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
  let moves := order_moves pos (gen_legal_moves pos) in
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
