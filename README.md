# POWL

POWL (PyPI package `powl`, version `2.3.7` in `powl/__init__.py`) is a process-mining library that discovers
models in the Partially Ordered Workflow Language 2.0 from event logs, and renders or exports them as BPMN
diagrams or Petri nets (PNML). `pyproject.toml` describes it as "POWL Miner: Process Mining with the Partially
Ordered Workflow Language". The underlying discovery method is described in Kourani, Park and van der Aalst,
*Unlocking Non-Block-Structured Decisions: Inductive Mining with Choice Graphs*
(https://arxiv.org/abs/2505.07052).

This checkout (`https://github.com/seanchatmangpt/POWL`) is a fork of `humam-kourani/POWL`, the repository
named in `pyproject.toml` `[project.urls]`; the upstream author is still the listed package author. On top of
the upstream miner the fork adds a receipted workflow runtime (`powl/runtime/`), SpiffWorkflow execution
(`powl/execution/spiff.py`), enterprise/TOGAF helpers (`powl/enterprise/`), a GGen capability contract
(`ggen.toml`, `ontology/`), and a small Rust validation workspace (`validation/`). `FORWARD_DEPLOYMENT.md`
describes the fork's place in the Chatman Ecosystem portfolio; `RESEARCH_ALIGNMENT.md` records the POWL 2.0
research contract the fork says it honours.

The library is licensed under the GNU Affero General Public License v3 or later (`LICENSE.txt`).

## Installing

Python 3.9 or later is required (`pyproject.toml` `requires-python`). Dependencies are read from
`requirements.txt` (`pm4py`, `graphviz`, `rustxes`, `streamlit`, `networkx`, `shapely`, `pandas>=2.2.0`,
`SpiffWorkflow==3.1.2`). `packages.txt` lists the system packages Streamlit Cloud installs: `graphviz` and
`nodejs`.

```bash
python -m pip install powl      # the published package (published by .github/workflows/publish.yml)
python -m pip install -e .      # or an editable install from a checkout of this repository
```

## Using the library

The public API is re-exported in `powl/__init__.py` from `powl/main.py`: `import_event_log`, `import_ocel`,
`discover`, `discover_from_dfg`, `discover_from_partially_ordered_log`, `discover_petri_net_from_ocel`,
`view`, `view_net`, `view_ocpn`, `save_visualization`, `save_visualization_net`, `convert_to_petri_net`,
`convert_from_workflow_net`, `convert_to_bpmn`, plus `read_powl_json` / `write_powl_json` from
`powl/io/powl_json.py`. `discover()` (`powl/main.py`) defaults to `POWLDiscoveryVariant.DECISION_GRAPH_CYCLIC`
and returns a `TaggedPOWL` (`powl/objects/tagged_powl/base.py`).

The example below follows `examples/powl_discovery.py`:

```python
import powl
from powl.discovery.total_order_based.inductive.variants.powl_discovery_varaints import (
    POWLDiscoveryVariant,
)

log = powl.import_event_log("examples/running-example.csv")
model = powl.discover(
    log,
    dfg_frequency_filtering_threshold=0.0,
    variant=POWLDiscoveryVariant.DECISION_GRAPH_CYCLIC,
)
powl.view(model)
powl.save_visualization(model, file_path="powl_vis.svg")

petri_net, initial_marking, final_marking = powl.convert_to_petri_net(model)
```

Other entry points: `examples/object_centric_discovery.py` and `app_po_based_discovery.py` for object-centric
and partial-order-based discovery (`powl/discovery/object_centric/`, `powl/discovery/partial_order_based/`),
and `examples/powl_example_with_pools_and_lanes.py` for BPMN diagrams with pools and lanes
(`powl/visualization/bpmn/resource_utils/`). `examples/hospital.csv` and `examples/running-example.csv` are
sample logs.

## Running as a Streamlit app

`app.py` wraps the miner in a Streamlit UI (`streamlit run app.py`); a hosted instance is at
https://powl-miner.streamlit.app/. The `Dockerfile` builds the same app on `python:3.11-slim` with Node.js 16
and Graphviz, exposes port 8501 and runs `uv run streamlit run app.py`. The upstream image is
`ghcr.io/humam-kourani/powl:latest`:

```bash
docker pull ghcr.io/humam-kourani/powl:latest
docker run -p 8501:8501 ghcr.io/humam-kourani/powl:latest
```

## Receipted workflow runtime

`powl/runtime/` (added in this fork) executes admitted `TaggedPOWL` models without giving model structure
ambient authority to perform effects. `powl/runtime/__init__.py` exports `WorkflowRunner`, `ActuationReceipt`,
`Standing`, `RunStore`, `InMemoryRunStore`, `RunnerConfig`, `RetryPolicy` and the selection policies from
`contracts.py`, `runner.py` and `store.py`. Business selection stays separate from actuation, and every
observable activity crosses a receipt-producing actuator boundary.

```python
from powl.objects.tagged_powl.activity import Activity
from powl.runtime import ActuationReceipt, Standing, WorkflowRunner

class Payments:
    async def actuate(self, command):
        # Use command.idempotency_key at the external system boundary.
        result = await charge(command.inputs)
        return ActuationReceipt(
            receipt_id=result.receipt_id,
            standing=Standing.ALIVE,
            output={"payment_id": result.payment_id},
        )

model = Activity(label="Charge card")
receipt = await WorkflowRunner(Payments()).run(
    model,
    run_id="order-7",
    workflow_id="checkout-v3",
)
```

For composite `PartialOrder` and `ChoiceGraph` models, each direct child must carry a stable
`attributes["execution_id"]` (`powl/runtime/runner.py` validates this), which keeps model identity, step
identity, replay and receipts independent of Python object addresses or set iteration order.

Runtime rules, as stated by the repository README (the runtime section was added to it by this fork in
commit `63560ed` on 2026-08-14) and the module:

- bounded asynchronous fan-out for partial orders while preserving predecessor barriers;
- explicit, persisted selection for non-forced choice-graph branches and variable frequency;
- stable run/model/step identity and idempotency keys;
- zero unreceipted retry: actuator exceptions and timeouts block the run because the external consequence is
  unknown;
- retries only after an actuator returns a persisted `BLOCKED` receipt marked `retryable=True`;
- run and step replay through a `RunStore`, including lease-aware step claims for distributed workers;
- expired claims are sealed `BLOCKED` and fence stale workers instead of re-actuating unknown consequences;
- typed `Standing` values in `powl/runtime/contracts.py`: `ALIVE`, `PARTIAL_ALIVE`, `BLOCKED`, `BUILD_BROKEN`,
  `UNSUPPORTED`, `REFUSED`, `UNKNOWN`.

`InMemoryRunStore` is the single-process reference implementation. Multi-worker deployments should implement
the `RunStore` protocol over a transactional database or strongly consistent key/value store so `bind_run`,
`claim_step` and `save_step` keep their atomic semantics across processes.

## Fork additions

- `powl/execution/spiff.py` executes POWL models through SpiffWorkflow (`SpiffWorkflow==3.1.2` in
  `requirements.txt`).
- `powl/enterprise/` (`ecosystem.py`, `lifecycle.py`, `togaf.py`) projects POWL models into ecosystem handoff,
  GGen manufacturing and TOGAF artefacts.
- `ggen.toml`, `ontology/ggen-runtime-capabilities.ttl` and `templates/ggen-runtime-capabilities.md.tera`
  define a GGen capability contract; `ggen/realizations/ws4-r2-powl-*` and `ws4-r3-powl-*` hold its generated
  `consumer-manufacturing-plan.json` outputs (20 files).
- `validation/mfw-cmca-orchestration-a808821c/` is a Rust 1.82 workspace (`mfw-auto-select`, `mfw-cmca-bridge`,
  `court`, version `26.9.1` in its `Cargo.toml`) checked by
  `.github/workflows/mfw-cmca-orchestration-a808821c.yml`.
- `.sjira/v26.9.29.md` registers the repository in the fleet ledger as "prior art" with standing `PARTIAL`.

Discovery variants are enumerated in
`powl/discovery/total_order_based/inductive/variants/powl_discovery_varaints.py`: `TREE`, `BRUTE_FORCE`,
`MAXIMAL`, `DYNAMIC_CLUSTERING`, `DECISION_GRAPH_MAX`, `DECISION_GRAPH_CLUSTERING`, `DECISION_GRAPH_CYCLIC`,
`DECISION_GRAPH_CYCLIC_STRICT`.

## Tests and continuous integration

Tests live in `tests/` (ten `test_*.py` modules plus `conftest.py`), covering the workflow runner, the POWL 2.0
research contract, SpiffWorkflow execution, the enterprise lifecycle and TOGAF projections. The workflows under
`.github/workflows/` run the runtime contract (Python 3.9 to 3.13, on paths under `powl/runtime/`), the
research contract (paths under `powl/` and `tests/`), the R88 GGen consumer check, the Rust validation
workspace, and the PyPI publish on changes to `powl/__init__.py`.

## Third-party licences

`THIRD_PARTY_LICENSES.txt` records that the project bundles `bpmn-auto-layout` (MIT), shipped as
`powl/js/layout.bundle.cjs` and invoked from `powl/visualization/bpmn/resource_utils/layouter.py`.

## Repository status

| Item | Value |
| --- | --- |
| As-of commit | `a7731383553` (`git -C /Users/sac/POWL rev-parse --verify 'a7731383553eb56e9fbd81086e2915bb0cc684ec^{commit}'`) |
| Branch | `main` (remote `https://github.com/seanchatmangpt/POWL`); the local checkout sits on `agent/lean4-formalization` |
| Primary language | Python: 21850 lines in 195 `.py` files; Rust 449 lines; bundled JS `powl/js/layout.bundle.cjs` 6739 lines. Command: `git ls-tree -r --name-only a7731383 \| grep '\.py$' \| while read f; do git show "a7731383:$f"; done \| wc -l` |
| Active source lines | 19301 lines under `powl/` (2001 under `tests/`). Command: `git ls-tree -r --name-only a7731383 \| grep '^powl/.*\.py$' \| while read f; do git show "a7731383:$f"; done \| wc -l` |
| Last commit date | 2026-09-29T13:05:26-07:00 (`git -C /Users/sac/POWL log -1 --format=%cI a7731383553eb56e9fbd81086e2915bb0cc684ec`) |
| Status | dormant |
| Status evidence | Last commit on `main` is 2026-09-29, 70 days before 2026-12-08; the only September commit is the `.sjira/v26.9.29.md` ledger entry, after 58 commits in 2026-08 (`git log a7731383 --format='%cd' --date=format:'%Y-%m' \| sort \| uniq -c`) |

The README was last changed at the tip in commit `4b9ef32` on 2026-08-14
(`git log -1 --format='%h %cI' a7731383 -- README.md`).
The tree has 256 files (`git ls-tree -r --name-only a7731383 | wc -l`).
