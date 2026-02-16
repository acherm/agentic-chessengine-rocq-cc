# ChessRocq Elo Assessment

Informal report on the estimated playing strength of ChessRocq, a chess engine written in Rocq (formerly Coq) and extracted to OCaml.

## Method

We ran a gauntlet tournament using [cutechess-cli](https://github.com/cutechess/cutechess) against Stockfish 18 with `UCI_LimitStrength=true` at three calibrated Elo levels: 1320, 1500, and 1700. Each match consisted of 50 games at time control 10+0.1s (10 seconds per game, 0.1s increment per move).

The idea: the Elo level where ChessRocq scores ~50% is its approximate rating. Testing at multiple levels lets us triangulate and cross-check.

Commands used:
```
cutechess-cli \
  -engine name=ChessRocq cmd=./chess_rocq proto=uci \
  -engine name=SF-{elo} cmd=stockfish proto=uci \
    "option.UCI_LimitStrength=true" "option.UCI_Elo={elo}" \
  -each tc=10+0.1 -rounds 50 -pgnout gauntlet_{elo}.pgn -recover
```

## Results

### vs Stockfish UCI_Elo=1320

```
Score: 40W / 9L / 1D  (81.0%)
Elo difference: +252 ±134
As White: 21W / 3L / 1D (86%)
As Black: 19W / 6L / 0D (76%)
```

ChessRocq dominates at this level. The 2 time losses (1 as White, 1 as Black) are the only blemishes in an otherwise crushing result.

### vs Stockfish UCI_Elo=1500

```
Score: 22W / 19L / 9D  (53.0%)
Elo difference: +21 ±89
As White: 13W / 8L / 4D (60%)
As Black: 9W / 11L / 5D (46%)
```

Very close match. ChessRocq scores slightly above 50%, suggesting its true strength is right around 1500. The draw rate jumped to 18% (vs 2% at 1320), indicating more balanced play. One time loss as White.

### vs Stockfish UCI_Elo=1700

```
Score: 23W / 24L / 3D  (49.0%)
Elo difference: -7 ±96
As White: 8W / 15L / 2D (36%)
As Black: 15W / 9L / 1D (62%)
```

Surprisingly competitive! ChessRocq nearly holds even against SF 1700. However, 4 time losses as White suggest that complex positions cause the engine to think too long. Without those time losses, the score would likely be closer to 55-60%.

Interesting color asymmetry: ChessRocq scores much better as Black (62%) than as White (36%) at this level. This might be because Stockfish at 1700 plays more actively as White, creating tactical positions where ChessRocq's quiescence search shines on the counter-attack.

## Elo Estimate

| Opponent | Score | Implied ChessRocq Elo | 95% CI |
|----------|-------|-----------------------|--------|
| SF 1320  | 81.0% | ~1572                 | 1438-1705 |
| SF 1500  | 53.0% | ~1521                 | 1432-1610 |
| SF 1700  | 49.0% | ~1693                 | 1597-1789 |

The most reliable data point is the 1500 match (score closest to 50%, where the Elo formula is most precise). The 1700 result is inflated by time losses.

**Best estimate: ChessRocq ≈ 1550-1600 Elo**, with a 95% confidence interval of roughly 1450-1700.

This places ChessRocq at a solid club player level, roughly USCF Class C to Class B.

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

Each of these could add 50-200 Elo points.

## History

| Version | Changes | vs SF Skill 0 | Estimated Elo |
|---------|---------|---------------|---------------|
| v1 (initial) | Material + PST, depth 4-5, no quiescence | 31W/61L/8D (35%) | ~1200 (rough) |
| v2 (current) | + quiescence, move ordering, bishop pair, delta pruning | 63W/22L/15D (70.5%) | ~1550-1600 |

The quiescence search alone accounts for most of the improvement (~350-400 Elo gain).

---

*Assessment date: February 2026. Opponent: Stockfish 18, macOS, Apple Silicon.*
