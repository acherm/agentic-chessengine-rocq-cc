#!/bin/bash
# Elo gauntlet: test ChessRocq against Stockfish at calibrated Elo levels
# Usage: bash gauntlet.sh

set -e

ENGINE="./chess_rocq"
ROUNDS=50
TC="10+0.1"

for elo in 1320 1500 1700; do
  echo "=== Testing vs Stockfish UCI_Elo=$elo ($ROUNDS games) ==="
  cutechess-cli \
    -engine name=ChessRocq cmd=$ENGINE proto=uci \
    -engine name=SF-${elo} cmd=stockfish proto=uci \
      "option.UCI_LimitStrength=true" "option.UCI_Elo=${elo}" \
    -each tc=$TC -rounds $ROUNDS \
    -pgnout gauntlet_${elo}.pgn -recover
  echo ""
done

echo "=== Summary ==="
echo "Use score % to estimate Elo: Elo_diff = -400 * log10(1/score - 1)"
echo "ChessRocq_Elo ≈ SF_Elo + Elo_diff"
