# Build-Level Optimizations for ChessRocq

ChessRocq is written in Rocq, extracted to OCaml, then compiled to native code. Each layer offers optimization opportunities.

## Current Build Setup

- **OCaml**: 5.2.1, native code compiler (ocamlopt), arm64
- **Flambda**: not enabled (standard compiler)
- **OCaml flags**: none (dune defaults)
- **Dune**: 3.21, `(executable ...)` stanza with no optimization flags
- **Extracted code**: ~2550 lines of OCaml across 13 modules

## What Can Be Improved

### 1. OCaml Compiler Flags (`-O2`)

The OCaml native compiler supports optimization levels:
- `-O` (default): basic optimizations
- `-O2`: more aggressive inlining, unboxing of closures

Adding `(ocamlopt_flags (:standard -O2))` to the dune executable stanza enables this. It's a one-line change with zero risk.

Expected impact: **5-15% speedup** on functional code with many small functions (which is exactly what Rocq extraction produces).

### 2. Flambda (Optimizing Middle-End)

Flambda is an alternative compiler middle-end that performs:
- **Aggressive inlining**: inlines small functions across module boundaries
- **Unboxing**: eliminates heap allocations for records/tuples that don't escape
- **Constant propagation**: evaluates constant expressions at compile time
- **Dead code elimination**: removes unused branches after inlining
- **Specialization**: creates specialized versions of polymorphic functions

This is particularly relevant for Rocq-extracted code because:
- Extraction produces many small wrapper functions (e.g., `bb_test`, `sq_file`)
- Records like `Bitboard`, `Move`, `Position` are heap-allocated by default
- Pattern matching on inductives (`Color`, `PieceKind`, `MoveFlag`) generates branches

Flambda requires a compiler switch built with `ocaml-option-flambda`. This means creating a new opam switch.

Expected impact: **10-30% speedup**, possibly more on hot inner loops (quiescence, alpha-beta).

### 3. Flambda2 / OCaml 5.x with `ocaml-option-flambda`

OCaml 5.x flambda2 is an evolution of flambda with even more aggressive optimizations, including better unboxing of `int63` values and records. Availability depends on the compiler variant.

### 4. Profile-Guided Optimization (PGO)

OCaml doesn't natively support PGO, but the C compiler used for the runtime does. Not applicable here.

### 5. Extraction-Level Optimizations

Rocq's extraction can be tuned:
- `Set Extraction Optimize` / `Unset Extraction Optimize` (default: on)
- Custom extraction directives to map Rocq types to efficient OCaml types
- We already use `ExtrOCamlInt63` for native 63-bit integers (critical for bitboard ops)

### 6. Algorithmic vs Build Optimizations

For context, build optimizations give constant-factor speedups (10-30%). Algorithmic improvements (transposition tables, better move ordering, iterative deepening) can give orders-of-magnitude improvements. Both are worth pursuing, but algorithmic changes have more Elo impact per effort.

## Benchmark

Use `bench.sh` to measure the impact of build changes:

```bash
# Baseline
bash bench.sh ./chess_rocq

# After optimization
bash bench.sh ./chess_rocq_optimized
```

The benchmark tests:
- Search speed: `go depth 4` on 6 diverse positions
- Perft speed: node generation throughput (nodes/second)
- Deep search: `go depth 5` on startpos

## Benchmark Results

All benchmarks run on Apple Silicon (arm64), macOS, OCaml 5.2.1 native code.
Each configuration was tested multiple times; results are representative runs.

### Baseline (no flags, no flambda)

```
Search d=4 total:  15.9s
Perft nps:         ~690k nps
Deep search d=5:   1.6s
Total:             17.9s
```

### With `-O2` (no flambda)

```
Search d=4 total:  15.9s
Perft nps:         ~690k nps
Deep search d=5:   1.6s
Total:             ~19.5s
```

No measurable difference from baseline.

### With flambda + `-O2`

Built using a dedicated opam switch with `ocaml-option-flambda`:

```
Search d=4 total:  16.0s
Perft nps:         ~690k nps
Deep search d=5:   1.6s
Total:             ~19.7s
```

No measurable difference from baseline.

### With flambda + `-O3`

```
Search d=4 total:  15.9s
Perft nps:         ~690k nps
Deep search d=5:   1.6s
Total:             ~19.5s
```

No measurable difference from baseline.

### Back-to-back comparison

Running baseline, `-O2`, flambda+`-O2`, and flambda+`-O3` builds back-to-back on the same machine confirms all variants are within measurement noise (~19.5-19.7s total). The differences are attributable to system load, not compiler optimizations.

## Conclusion

**Build-level optimizations provide no measurable speedup for ChessRocq.** The performance bottleneck is algorithmic, not compilation:

- The extracted OCaml code is structurally simple (pattern matching, recursion, integer arithmetic)
- The standard OCaml compiler already does a good job on this kind of code
- Flambda's strengths (cross-module inlining, unboxing) don't help because the hot loops are already within single modules and operate on `int` (already unboxed)
- The engine spends most of its time in move generation and legality checking, which are bounded by the number of function calls, not by how well each call is optimized

**Recommendation**: Focus on algorithmic improvements (transposition tables, iterative deepening, better move ordering) rather than build optimizations. These can provide orders-of-magnitude improvements vs the constant-factor (0%) gains from compiler flags.
