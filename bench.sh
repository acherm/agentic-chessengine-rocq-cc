#!/bin/bash
# Performance benchmark for ChessRocq engine
# Measures raw search speed on a fixed set of positions at fixed depths.
# Use this to compare builds (e.g., with/without -O2, flambda, etc.)
#
# Usage:
#   bash bench.sh                # benchmark ./chess_rocq
#   bash bench.sh ./other_build  # benchmark a different binary

set -e

ENGINE="${1:-./chess_rocq}"

if [ ! -x "$ENGINE" ]; then
  echo "Error: $ENGINE not found or not executable"
  exit 1
fi

echo "=== ChessRocq Performance Benchmark ==="
echo "Engine: $ENGINE"
echo "Date:   $(date)"
echo ""

# ---- Benchmark positions ----
# A mix of opening, middlegame, tactical, and endgame positions
declare -a POSITIONS=(
  "startpos"
  "fen r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1"
  "fen r1bqkbnr/pppppppp/2n5/8/4P3/5N2/PPPP1PPP/RNBQKB1R b KQkq - 2 2"
  "fen r2q1rk1/ppp2ppp/2np1n2/2b1p1B1/2B1P1b1/2NP1N2/PPP2PPP/R2Q1RK1 w - - 4 8"
  "fen 8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1"
  "fen r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1"
)
declare -a POS_NAMES=(
  "startpos"
  "kiwipete"
  "sicilian"
  "middlegame"
  "endgame"
  "position4"
)

# ---- Bench 1: Search speed (depth 4) ----
echo "--- Search speed: go depth 4 ---"
TOTAL_SEARCH=0
for i in "${!POSITIONS[@]}"; do
  POS="${POSITIONS[$i]}"
  NAME="${POS_NAMES[$i]}"
  T0=$(python3 -c "import time; print(time.time())")
  printf "position %s\ngo depth 4\nquit\n" "$POS" | "$ENGINE" > /dev/null 2>&1
  T1=$(python3 -c "import time; print(time.time())")
  ELAPSED=$(python3 -c "print(f'{$T1 - $T0:.3f}')")
  TOTAL_SEARCH=$(python3 -c "print(f'{$TOTAL_SEARCH + $T1 - $T0:.3f}')")
  printf "  %-12s %6ss\n" "$NAME" "$ELAPSED"
done
echo "  ---"
printf "  %-12s %6ss\n" "TOTAL" "$TOTAL_SEARCH"
echo ""

# ---- Bench 2: Perft speed ----
echo "--- Perft speed ---"
TOTAL_PERFT=0
declare -a PERFT_POS=("startpos" "fen r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1")
declare -a PERFT_NAMES=("startpos" "kiwipete")
declare -a PERFT_DEPTH=(4 3)
declare -a PERFT_EXPECTED=(197281 97862)

for i in "${!PERFT_POS[@]}"; do
  POS="${PERFT_POS[$i]}"
  NAME="${PERFT_NAMES[$i]}"
  DEPTH="${PERFT_DEPTH[$i]}"
  EXPECTED="${PERFT_EXPECTED[$i]}"
  T0=$(python3 -c "import time; print(time.time())")
  RESULT=$(printf "position %s\nperft %d\nquit\n" "$POS" "$DEPTH" | "$ENGINE" 2>/dev/null | grep "Nodes:" | awk '{print $2}')
  T1=$(python3 -c "import time; print(time.time())")
  ELAPSED=$(python3 -c "print(f'{$T1 - $T0:.3f}')")
  NPS=$(python3 -c "t=$T1-$T0; print(f'{int($RESULT/t):,}') if t > 0 else print('inf')")
  TOTAL_PERFT=$(python3 -c "print(f'{$TOTAL_PERFT + $T1 - $T0:.3f}')")
  OK="OK"
  [ "$RESULT" != "$EXPECTED" ] && OK="FAIL"
  printf "  %-12s d=%d  %8s nodes  %6ss  %10s nps  [%s]\n" "$NAME" "$DEPTH" "$RESULT" "$ELAPSED" "$NPS" "$OK"
done
echo "  ---"
printf "  %-12s %36ss\n" "TOTAL" "$TOTAL_PERFT"
echo ""

# ---- Bench 3: Deep search (single position, depth 5) ----
echo "--- Deep search: startpos depth 5 ---"
T0=$(python3 -c "import time; print(time.time())")
printf "position startpos\ngo depth 5\nquit\n" | "$ENGINE" > /dev/null 2>&1
T1=$(python3 -c "import time; print(time.time())")
ELAPSED=$(python3 -c "print(f'{$T1 - $T0:.3f}')")
printf "  startpos d=5  %6ss\n" "$ELAPSED"
echo ""

# ---- Summary ----
GRAND_TOTAL=$(python3 -c "print(f'{$TOTAL_SEARCH + $TOTAL_PERFT + $T1 - $T0:.3f}')")
echo "=== TOTAL BENCHMARK TIME: ${GRAND_TOTAL}s ==="
