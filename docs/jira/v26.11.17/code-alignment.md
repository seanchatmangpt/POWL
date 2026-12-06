# code-alignment — POWL v26.11.17

Standing: PASS

## Identity
- Path: `/Users/sac/POWL`
- Branch at generation: agent/lean4-formalization
- HEAD: b1324deb45e5bb396f972e18dc8e14cce1fd55ab
- Tracked files: 256
- Tracked docs markdown: 7

## Build manifests (tracked at the commit above)
- `pyproject.toml`
- `Dockerfile`
- `README.md`

## Top-level layout (tracked file counts)
- `.`: 18
- `.github`: 4
- `POWL`: 14
- `docs`: 7
- `examples`: 7
- `powl`: 188
- `tests`: 18

## Prior doc waves
- `docs/jira/v26.9.19`
- `docs/jira/v26.11.16`

## Falsifiers
- Any tracked path above absent at HEAD, or a count differing from `git ls-files`.
- HEAD sha not equal to or an ancestor of the live HEAD.

## Acceptance
```bash
python3 ~/zcode-cli/scripts/docs_v261117.py validate /Users/sac/POWL
```
Expected: exit 0 and `PASS`.

## See Also
- `~/zcode-cli/scripts/docs_v261117.py`
