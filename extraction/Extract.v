From Stdlib Require Import Uint63 List.
From Stdlib Require Import ExtrOcamlBasic ExtrOcamlNatInt ExtrOCamlInt63.

From ChessRocq Require Import Types Bitboard Board MoveGen Eval Search Engine.

Separate Extraction
  engine_move
  find_best_move
  gen_legal_moves
  make_move
  start_position
  piece_at
  evaluate
  is_in_check
  is_checkmate
  is_stalemate
  bb_to_list
  bb_popcount
  sq_file
  sq_rank
  square_of_fr
  opp_color
  color_eqb
  piecekind_eqb
  flag_eqb
  move_eqb.
