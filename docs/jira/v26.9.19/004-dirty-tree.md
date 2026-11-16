# POWL: commit or clean uncommitted changes

- Standing: OPEN
- Created: 2026-09-19 (v26.9.19 gh survey wave)
- Source: working tree dirty at survey time
- Evidence: `git status --porcelain` → 6 path(s) (tracked-modified: 3, untracked: 3); sample:  M powl/execution/__init__.py; M powl/execution/adapters/bindings.py; M powl/execution/engine.py;?? powl/execution/phases.py;?? tests/test_execution_on_fire_incremental.py;

## Work to complete
- Review the 3 tracked-modified path(s); commit them as atomic pieces on a purpose branch, or revert what is transient.
- For the 3 untracked path(s): add intentional files to git and commit; gitignore or delete build artifacts/temp files.
- Note: this survey's ticket files under docs/jira/v26.9.19/ are intentionally uncommitted; include or exclude them deliberately in the commit plan.

## Acceptance
- `git status --porcelain` is clean (except items deliberately deferred and recorded here).

## History
- 2026-09-19 | OPEN | survey found dirty tree | 6 paths (T3/U3) | commit/clean pending
