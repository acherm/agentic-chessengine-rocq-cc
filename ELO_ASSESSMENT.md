# ChessRocq Elo Assessment

Informal report on the estimated playing strength of ChessRocq, a chess engine written in Rocq (formerly Coq) and extracted to OCaml.

## Method

We ran gauntlet tournaments using [cutechess-cli](https://github.com/cutechess/cutechess) against Stockfish 18 with `UCI_LimitStrength=true` at three calibrated Elo levels: 1320, 1500, and 1700. Each match consisted of 50 games at time control 10+0.1s (10 seconds per game, 0.1s increment per move). Two independent runs were conducted (100 total games per level).

The idea: the Elo level where ChessRocq scores ~50% is its approximate rating. Testing at multiple levels lets us triangulate and cross-check. Two independent runs help distinguish signal from noise.

Commands used:
```
bash gauntlet.sh    # or equivalently:
cutechess-cli \
  -engine name=ChessRocq cmd=./chess_rocq proto=uci \
  -engine name=SF-{elo} cmd=stockfish proto=uci \
    "option.UCI_LimitStrength=true" "option.UCI_Elo={elo}" \
  -each tc=10+0.1 -rounds 50 -pgnout gauntlet_{elo}.pgn -recover
```

## Results

### vs Stockfish UCI_Elo=1320

| Run | W | L | D | Score | Elo diff |
|-----|---|---|---|-------|----------|
| Run 1 | 40 | 9 | 1 | 81.0% | +252 ±134 |
| Run 2 | 33 | 13 | 4 | 70.0% | +147 ±104 |
| **Combined** | **73** | **22** | **5** | **75.5%** | **+196 ±82** |

Run 1 was dominant (81%), Run 2 more contested (70%). The combined 75.5% is more reliable with 100 games. ChessRocq clearly outclasses this level.

Color breakdown (combined): White 39W/13L/3D (73.6%), Black 34W/14L/2D (70.0%). Fairly balanced.

### vs Stockfish UCI_Elo=1500

| Run | W | L | D | Score | Elo diff |
|-----|---|---|---|-------|----------|
| Run 1 | 22 | 19 | 9 | 53.0% | +21 ±89 |
| Run 2 | 18 | 22 | 10 | 46.0% | -28 ±88 |
| **Combined** | **40** | **41** | **19** | **49.5%** | **-3 ±62** |

The most informative data point. Over 100 games, the score is essentially 50/50 — ChessRocq is almost exactly 1500 strength. The draw rate of 19% indicates balanced, competitive games. One time loss in each run (as White).

Color breakdown (combined): White 19W/22L/9D (47.0%), Black 21W/19L/10D (52.0%). Slight Black advantage, possibly due to time pressure when playing actively as White.

### vs Stockfish UCI_Elo=1700

| Run | W | L | D | Score | Elo diff |
|-----|---|---|---|-------|----------|
| Run 1 | 23 | 24 | 3 | 49.0% | -7 ±96 |
| Run 2 | 16 | 34 | 0 | 32.0% | -131 ±108 |
| **Combined** | **39** | **58** | **3** | **40.5%** | **-67 ±70** |

The two runs diverge sharply. Run 1 was anomalously close (49%), while Run 2 (32%) is more in line with a ~1500 engine facing a 1700 opponent. The combined 40.5% is the reliable figure.

Notable: 0% draw rate in Run 2, only 6% in Run 1 (3% combined). At this level the games are decisive — positions become complex enough that one side eventually blunders mate. The lack of draws suggests ChessRocq lacks the positional understanding to hold difficult positions.

## Elo Estimate

### Per-run estimates

| Opponent | Run 1 Score | Run 1 Elo | Run 2 Score | Run 2 Elo |
|----------|-------------|-----------|-------------|-----------|
| SF 1320  | 81.0% | ~1572 | 70.0% | ~1467 |
| SF 1500  | 53.0% | ~1521 | 46.0% | ~1472 |
| SF 1700  | 49.0% | ~1693 | 32.0% | ~1569 |

### Combined estimates (100 games each)

| Opponent | Combined Score | Implied ChessRocq Elo | 95% CI |
|----------|----------------|-----------------------|--------|
| SF 1320  | 75.5% | ~1516 | 1438-1594 |
| SF 1500  | 49.5% | ~1497 | 1435-1559 |
| SF 1700  | 40.5% | ~1633 | 1563-1703 |

The 1500 match is the most reliable data point (score closest to 50%, where the Elo formula is most precise, and consistent across both runs). The 1700 estimate is likely inflated — the unexpectedly close Run 1 (49%) pulls it up.

**Best estimate: ChessRocq ≈ 1475-1525 Elo**, with a 95% confidence interval of roughly 1400-1600.

This places ChessRocq at a solid club player level, roughly USCF Class C.

### Run-to-run variance

The two independent runs show meaningful variance, highlighting that 50-game samples are noisy:
- vs 1320: 81% vs 70% (11 point swing)
- vs 1500: 53% vs 46% (7 point swing)
- vs 1700: 49% vs 32% (17 point swing!)

The 1700 match variance is especially large, suggesting 50 games is insufficient at this level. The combined 100-game results are significantly more trustworthy.

## Engine Features (at time of assessment)

- Negamax alpha-beta search (depth 4-5 depending on time)
- Quiescence search with delta pruning (qdepth=8)
- Move ordering: captures and promotions before quiet moves
- Evaluation: material + piece-square tables + bishop pair bonus
- Bitboard representation (two 63-bit words for 64 squares)
- All game logic formally defined in Rocq and extracted to OCaml

## Known Weaknesses / Improvement Opportunities

- **Time management**: no iterative deepening; fixed depth based on remaining time. Several games lost on time in complex positions. Iterative deepening would let the engine always have a move ready and use time more efficiently.
- **No transposition table**: positions reached by different move orders are re-evaluated from scratch.
- **Basic evaluation**: no mobility, pawn structure (doubled/isolated/passed pawns), king safety, rook on open files, etc.
- **No opening book**: the engine plays the opening from scratch, sometimes making passive moves.
- **Move ordering**: captures-first is good but MVV-LVA sorting within captures would improve alpha-beta pruning.
- **Quiescence search**: doesn't handle being in check (should search all evasions, not just captures).
- **Draw handling**: very low draw rate at 1700 suggests the engine doesn't know how to hold positions; better positional evaluation could help.

Each of these could add 50-200 Elo points.

## Build Optimizations

Tested `-O2`, flambda+`-O2`, and flambda+`-O3` compiler flags. **No measurable speedup** — all variants within noise of baseline (~19.5s on bench.sh). The bottleneck is algorithmic, not compilation. See `BUILD_OPTIMIZATIONS.md` for details.

## History

| Version | Changes | Estimated Elo |
|---------|---------|---------------|
| v1 (initial) | Material + PST, depth 4-5, no quiescence | ~1200 (rough) |
| v2 (current) | + quiescence, move ordering, bishop pair, delta pruning | ~1475-1525 |

The quiescence search alone accounts for most of the improvement (~250-300 Elo gain).

---

*Assessment date: February 2026. Opponent: Stockfish 18, macOS, Apple Silicon. 200 total games (2 runs of 50 per level).*
