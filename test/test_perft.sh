#!/bin/bash
# Perft test suite for ChessRocq engine
set -e

ENGINE="${1:-./chess_rocq}"
PASS=0
FAIL=0

run_perft() {
  local fen="$1"
  local depth="$2"
  local expected="$3"
  local name="$4"

  local cmd=""
  if [ "$fen" = "startpos" ]; then
    cmd="position startpos"
  else
    cmd="position fen $fen"
  fi

  local result=$(printf "%s\nperft %d\nquit\n" "$cmd" "$depth" | "$ENGINE" 2>/dev/null | grep "Nodes:" | awk '{print $2}')

  if [ "$result" = "$expected" ]; then
    echo "PASS: $name depth=$depth: $result"
    PASS=$((PASS + 1))
  else
    echo "FAIL: $name depth=$depth: got $result, expected $expected"
    FAIL=$((FAIL + 1))
  fi
}

echo "=== ChessRocq Perft Test Suite ==="
echo ""

# Starting position
run_perft "startpos" 1 20 "startpos"
run_perft "startpos" 2 400 "startpos"
run_perft "startpos" 3 8902 "startpos"
run_perft "startpos" 4 197281 "startpos"

# Kiwipete
run_perft "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1" 1 48 "kiwipete"
run_perft "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1" 2 2039 "kiwipete"
run_perft "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1" 3 97862 "kiwipete"

# Position 3 (rook-heavy)
run_perft "8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1" 1 14 "position3"
run_perft "8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1" 2 191 "position3"
run_perft "8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1" 3 2812 "position3"

# Position 4
run_perft "r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1" 1 6 "position4"
run_perft "r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1" 2 264 "position4"
run_perft "r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1" 3 9467 "position4"

# Position 5
run_perft "rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8" 1 44 "position5"
run_perft "rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8" 2 1486 "position5"
run_perft "rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8" 3 62379 "position5"

echo ""
echo "=== Results: $PASS passed, $FAIL failed ==="
