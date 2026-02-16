#!/bin/bash
# Elo gauntlet: test ChessRocq against Stockfish at calibrated Elo levels
#
# Usage:
#   bash gauntlet.sh                          # defaults: 50 rounds, 10+0.1, vs 1320/1500/1700
#   bash gauntlet.sh -r 200 -e 1500 -e 1700  # 200 rounds vs 1500 and 1700 only
#   bash gauntlet.sh -r 100 -t 30+0.3        # 100 rounds, 30s+0.3s increment
#   bash gauntlet.sh -c ./my_engine          # test a different binary
#   bash gauntlet.sh -s stockfish_16          # use a different Stockfish binary
#   bash gauntlet.sh -o results              # output PGNs to results/ directory

set -e

# ---- Defaults ----
ENGINE="./chess_rocq"
ENGINE_NAME="ChessRocq"
SF_CMD="stockfish"
ROUNDS=50
TC="10+0.1"
OUTDIR="."
ELOS=()

# ---- Parse arguments ----
while [[ $# -gt 0 ]]; do
  case "$1" in
    -r|--rounds)   ROUNDS="$2";      shift 2 ;;
    -e|--elo)      ELOS+=("$2");     shift 2 ;;
    -t|--tc)       TC="$2";          shift 2 ;;
    -c|--cmd)      ENGINE="$2";      shift 2 ;;
    -n|--name)     ENGINE_NAME="$2"; shift 2 ;;
    -s|--stockfish) SF_CMD="$2";     shift 2 ;;
    -o|--outdir)   OUTDIR="$2";      shift 2 ;;
    -h|--help)
      sed -n '2,9p' "$0" | sed 's/^# *//'
      exit 0 ;;
    *) echo "Unknown option: $1"; exit 1 ;;
  esac
done

# Default Elo levels if none specified
if [ ${#ELOS[@]} -eq 0 ]; then
  ELOS=(1320 1500 1700)
fi

mkdir -p "$OUTDIR"

# ---- Run matches ----
echo "Engine:  $ENGINE ($ENGINE_NAME)"
echo "SF:      $SF_CMD"
echo "Rounds:  $ROUNDS per level"
echo "TC:      $TC"
echo "Levels:  ${ELOS[*]}"
echo ""

for elo in "${ELOS[@]}"; do
  PGN="$OUTDIR/gauntlet_${elo}.pgn"
  echo "=== vs Stockfish UCI_Elo=$elo ($ROUNDS games) ==="
  cutechess-cli \
    -engine name="$ENGINE_NAME" cmd="$ENGINE" proto=uci \
    -engine name="SF-${elo}" cmd="$SF_CMD" proto=uci \
      "option.UCI_LimitStrength=true" "option.UCI_Elo=${elo}" \
    -each tc="$TC" -rounds "$ROUNDS" \
    -pgnout "$PGN" -recover
  echo ""
done

# ---- Summary ----
echo "=== Summary ==="
echo "Formula: Elo_diff = -400 * log10(1/score - 1)"
echo "         ${ENGINE_NAME}_Elo ≈ SF_Elo + Elo_diff"
echo ""
echo "PGN files in: $OUTDIR/"
