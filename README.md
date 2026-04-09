# ChessRocq

A chess engine written entirely in [Rocq](https://rocq-prover.org/) (formerly Coq), extracted to OCaml, and playable via the UCI protocol.

All game logic -- move generation, evaluation, and search -- is defined in Rocq and mechanically extracted to OCaml for execution. Only the UCI protocol handler (`main.ml`) is hand-written OCaml.

**Authors:** Mathieu Acher and Claude Code (Opus), February 2026.

## Architecture

The engine is structured as a pipeline of Rocq modules, each with a single responsibility:

```
Types.v          Core types: Color, PieceKind, Square, Move, CastlingRights, MoveFlag
    |
Bitboard.v       Two-word bitboard (lo: bits 0-62, hi: bit 0 = square 63)
    |
Board.v          Position record (12 piece bitboards + game state)
    |
Attacks.v        Attack generation: pawn, knight, king, sliding rays (bishop/rook/queen)
    |
MoveGen.v        Pseudo-legal & legal move generation, make_move, check/mate/stalemate
    |
Eval.v           Material counting + piece-square tables + bishop pair bonus
    |
Search.v         Negamax alpha-beta with quiescence search and delta pruning
    |
Engine.v         Top-level entry point: engine_move(pos, depth)
```

**Extraction layer** (`extraction/`):
- `Extract.v` maps Rocq types to OCaml equivalents (Uint63 to int63, etc.)
- `main.ml` implements the UCI protocol, FEN parsing, and time management

### Bitboard representation

Rocq's native integer type (`Uint63`) is 63 bits wide, which is one bit short for a 64-square chessboard. ChessRocq uses a two-word record:

- `lo : int` -- bits 0-62 represent squares 0-62
- `hi : int` -- bit 0 represents square 63

All bitwise operations (AND, OR, XOR, NOT, popcount, LSB) operate on both words. In practice, square 63 (h8) is the only one that touches `hi`, so most operations stay in a single word.

### Evaluation

- **Material:** Pawn=100, Knight=320, Bishop=330, Rook=500, Queen=900 (centipawns)
- **Piece-square tables:** Per-piece positional bonuses (center control, advancement, king safety)
- **Bishop pair:** +30 cp if a side has two or more bishops
- Scores use an offset of 10000 to stay positive in Uint63 arithmetic

### Search

- **Negamax alpha-beta** with depth 4-5 (adaptive based on remaining time)
- **Quiescence search** at leaf nodes (captures only, qdepth up to 8) with delta pruning
- **Move ordering:** Captures and promotions searched before quiet moves
- No transposition table, no iterative deepening, no opening book

## Prerequisites

- **OCaml** 5.x (tested with 5.2.1)
- **Rocq** 9.1.0
- **dune** >= 3.21
- **opam** packages: `zarith`, `rocq-runtime`
- For Elo assessment: [cutechess-cli](https://github.com/cutechess/cutechess) and [Stockfish](https://stockfishchess.org/)

Recommended: use a dedicated opam switch.

```bash
opam switch create chess-rocq 5.2.1
eval $(opam env --switch=chess-rocq)
opam install rocq.9.1.0 zarith dune
```

On macOS with Homebrew, GNU binutils `ar` may conflict with the system one. If you get linker errors, prefix the build with:

```bash
export PATH="/usr/bin:$PATH"
```

## Building

```bash
dune build
```

This compiles the Rocq theories, extracts them to OCaml, and produces the native binary. The engine executable is at:

```
_build/default/extraction/main.exe
```

You can copy it somewhere convenient:

```bash
cp _build/default/extraction/main.exe ./chess_rocq
```

## Running

### Interactive UCI

```bash
./chess_rocq
```

Then type UCI commands:

```
uci
isready
position startpos
go depth 4
```

### Playing against it

Any UCI-compatible GUI works (Arena, CuteChess, etc.). Point it to the `chess_rocq` binary.

### Perft validation

The engine supports a `perft` command for move generation correctness testing:

```bash
# Inside the UCI session:
position startpos
perft 4
```

Or run the automated test suite:

```bash
bash test/test_perft.sh
```

This validates against known perft results for the starting position, Kiwipete, and several other standard positions.

## Elo Assessment

ChessRocq was assessed via gauntlet tournaments against Stockfish 18 (`UCI_LimitStrength`) using [cutechess-cli](https://github.com/cutechess/cutechess).

### Results (200 games, February 2026)

| Opponent Elo | Games | Score | Implied ChessRocq Elo |
|--------------|-------|-------|-----------------------|
| 1320         | 100   | 75.5% | ~1516                 |
| 1500         | 100   | 49.5% | ~1497                 |
| 1700         | 100   | 40.5% | ~1633                 |

**Estimated Elo: ~1500** (95% CI: 1400-1600), roughly USCF Class C / solid club player.

The 1500 match is the most informative data point: near-50% score over 100 games, with a 19% draw rate indicating competitive play. See [ELO_ASSESSMENT.md](ELO_ASSESSMENT.md) for the full report.

### Running your own tournament

```bash
bash gauntlet.sh
```

By default this runs 50 rounds at 10+0.1s time control against Stockfish at Elo 1320, 1500, and 1700. Customize with flags:

```bash
bash gauntlet.sh -r 100 -e "1400 1500 1600" -t "5+0.05"
```

### Performance benchmark

```bash
bash bench.sh
```

Measures search speed across 6 fixed positions (~19.5s total, ~690k nodes/sec on Apple Silicon).

## Project Structure

```
chess-Rocq/
  theories/
    Types.v          Type definitions (Color, Piece, Square, Move, ...)
    Bitboard.v       Two-word bitboard operations
    Board.v          Position representation and manipulation
    Attacks.v        Attack/ray generation, square-attacked queries
    MoveGen.v        Move generation, make_move, legality, check/mate
    Eval.v           Static evaluation (material + PST + bishop pair)
    Search.v         Alpha-beta search with quiescence
    Engine.v         Top-level interface
  extraction/
    Extract.v        Rocq-to-OCaml extraction directives
    main.ml          UCI protocol handler, FEN parser, time management
    dune             Build rules (extraction + executable)
  test/
    test_perft.sh    Perft correctness tests
  bench.sh           Performance benchmark
  gauntlet.sh        Elo gauntlet tournament runner
  ELO_ASSESSMENT.md  Detailed Elo rating report
  BUILD_OPTIMIZATIONS.md  Compiler optimization analysis
  dune-project       Dune project configuration
```

## Known Limitations and Improvement Opportunities

- **No transposition table** -- positions reached by different move orders are re-evaluated
- **No iterative deepening** -- fixed depth per move, no "always have a move ready" safety net
- **Basic evaluation** -- no pawn structure, mobility, king safety, rook on open files
- **No opening book** -- plays from scratch, sometimes making passive early moves
- **Primitive move ordering** -- captures-first is good, but no MVV-LVA, killer moves, or history heuristic
- **Quiescence gaps** -- doesn't search check evasions, only captures
- **Low draw rate at higher levels** -- lacks positional understanding to hold difficult positions

Each of these could add 50-200 Elo points.

## On Formal Verification

ChessRocq is written in Rocq but **contains no proofs**. The codebase is purely definitional: ~150 `Definition`, `Fixpoint`, `Record`, and `Inductive` declarations, with zero `Theorem`, `Lemma`, or `Proof` commands.

What Rocq provides here is:
- **Type safety:** The extraction to OCaml is mechanized and type-checked. The OCaml code faithfully mirrors the Rocq definitions -- there is no manual translation step where bugs could be introduced.
- **Totality checking:** Rocq's termination checker ensures all functions terminate (the `Fixpoint` definitions use structural recursion or bounded fuel parameters).
- **A foundation for future proofs:** The definitions are written in a language where properties *could* be stated and proved -- e.g., that legal move generation never produces illegal moves, that `make_move` preserves board invariants, or that evaluation is symmetric. None of this has been done yet.

This is an experiment in using a proof assistant as a *programming language*, not (yet) as a verification tool. The engine's correctness is validated empirically via perft tests, not formally proved.

## License

This project was created as an experiment in using a proof assistant (Rocq) to build a chess engine, with the extraction mechanism bridging Rocq definitions and executable OCaml code.
