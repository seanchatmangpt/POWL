# POWL migration plan v26.11.16

Standing: UNVERIFIED

## Identity
- Path: /Users/sac/POWL
- Remote: https://github.com/seanchatmangpt/POWL
- Branch: agent/lean4-formalization@1e22be4 (tracks origin/agent/lean4-formalization)
- Last commit: 2026-08-14 | commits: 335 | size: 5 MB
- Languages/build: Python (pyproject.toml, requirements.txt, Streamlit app.py), Lean 4
  (lakefile.toml, lean-toolchain, Main.lean), Dockerfile
- Nested repos: none

## Observed state
- Dirty (3): powl/execution/__init__.py, powl/execution/adapters/bindings.py,
  powl/execution/engine.py
- Untracked (8): docs/jira/, powl/execution/phases.py,
  tests/test_execution_on_fire_incremental.py, tests/test_phase_boundaries.py
- ahead 0 / behind 0 vs upstream; stash 0; unpushed local branches 0
- Local `main` is behind origin/main by 59 (feature branch is the working head)
- Build/dep dirs: none present (no .venv, no .lake observed at top level)
- Submodules: none

## What it is
Fork of the POWL Miner (process discovery with Partially Ordered Workflow Language 2.0,
Streamlit app) extended with a Lean 4 formalization and a concurrent execution engine
("Fortune-5 runner": phases, adapters, separability classifier).

## Classification
WARM — census value stands; last commit 3 months ago, small in-progress execution-engine edits.

## Migration risk
MEDIUM — 3 modified engine files + 3 untracked source/test files (phases.py, two tests) would
be lost. No stashes, no unpushed branches, no local-only data files observed.

## Recommended action
COMMIT-PUSH
1. `cd /Users/sac/POWL && git status --porcelain` — confirm the 6 work files listed above.
2. `git add powl/execution tests/test_execution_on_fire_incremental.py \
   tests/test_phase_boundaries.py docs/jira && git commit -m "wip: execution phases + tests"`
3. `git push origin agent/lean4-formalization`
4. DECISION: merge agent/lean4-formalization into main, or keep as long-lived branch?
5. On new machine: `git clone https://github.com/seanchatmangpt/POWL && git checkout \
   agent/lean4-formalization`. Do not rsync the directory.

## First commands on the new machine
- `pip install -r requirements.txt && pytest tests/` (stated, not run)
- `lake build` for the Lean 4 side (stated, not run)

## See Also
- ../v26.9.19/
- /Users/sac/docs/jira/v26.11.16/README.md
