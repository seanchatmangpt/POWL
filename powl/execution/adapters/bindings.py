"""Real, thin adapter layering caller-supplied action bindings and evidence
recording on top of :func:`powl.execution.engine.replay_concurrent`.

Honesty about what this reuses vs. what it adds
------------------------------------------------
This module does NOT reimplement or fork any firing/concurrency logic. It
reuses ``replay_concurrent`` as-is, driving it with a real ``on_fire``
callback, and lets the engine's own ``_run_node_concurrent`` /
``_run_partial_order_concurrent`` machinery do all real structural firing
and node-level concurrency exactly as documented in ``engine.py``.
``engine.py`` remains the only place in this whole package that constructs
a ``ThreadPoolExecutor`` for *node-level* (structural POWL-firing)
concurrency.

This module adds a SECOND, independent ``ThreadPoolExecutor`` -- scoped
ONLY to invoking caller-supplied ``action_bindings`` callables, never to
firing POWL structure. Naming both pools and why they are separate:

* ``engine.py``'s pool fires POWL structure -- it decides *which* node fires
  *when*, based on real DAG generations inside a ``PartialOrder``.
* this module's pool invokes caller side effects -- once the engine has
  already decided a node fired, this pool calls whatever real callable the
  caller registered for that node's label.

Be precise about isolation, not merely asserted
-------------------------------------------------
Read literally, per the real, current ``replay_concurrent`` signature in
``engine.py``: ``on_fire: Callable[[ExecutionStep], Any] | None`` is invoked
incrementally, DURING the walk -- never buffered until the whole replay
returns. For a sequential fire (a plain ``Activity``, a ``ChoiceGraph`` path
selection, or a single-member ``PartialOrder`` generation) it fires right
after that individual step is appended. For a genuine multi-member
``PartialOrder`` generation fired concurrently, it fires once that specific
generation's workers have all joined and their sub-traces are merged onto
the calling thread's trace -- a real per-round boundary, at the
generation-merge point inside ``_run_partial_order_concurrent``, not at the
end of the whole replay. Always sequentially, on the calling thread only,
in the same deterministic order as the final returned trace -- never from a
worker thread (verified in this module's own read of ``engine.py`` before
writing this note).

This module's own ``_on_fire`` callback (below) does nothing but accumulate
each step into ``fired`` in that same real order as it arrives -- it never
invokes an ``action_bindings`` callable itself. Consequently there is still
no live pipeline-style overlap between structural firing and binding
invocation in THIS module: bindings are only invoked, as a real concurrent
batch, once ``replay_concurrent`` has fully returned and ``fired`` holds
every step. That isolation is a real design choice of this adapter (kept
because a caller-supplied binding could arbitrarily block or reorder
recording if invoked from inside a generation-merge callback), not a
limitation of what the underlying engine now exposes -- the engine's
``on_fire`` is genuinely incremental as of this module's most recent
verification; this module simply chooses not to invoke bindings from it.
What IS real: this module's own binding-invocation pool fires all matched
bindings for the whole replay CONCURRENTLY with each other (not one at a
time), exactly mirroring engine.py's own (a)-(e) discipline for a single
batch -- invoke concurrently, collect results/errors per-index, then
report/record sequentially in deterministic order, re-raising the first
error (in that same deterministic order) only after recording every step.

Because this module chooses to batch all bindings after the full replay
rather than per-generation, "the round" this module records/raises over is
still the entire replay's fired-step sequence for one
``replay_with_bindings`` call -- a real choice made by this module, not a
constraint of the underlying ``on_fire`` API.
"""

from __future__ import annotations

from concurrent.futures import ThreadPoolExecutor
from typing import Any, Callable, Mapping

from ...objects.tagged_powl.base import TaggedPOWL
from ..engine import (
    Chooser,
    ExecutionStep,
    RepeatDecider,
    _DEFAULT_MAX_STEPS,
    replay_concurrent,
)
from .evidence import EvidenceRecorder

__all__ = ["replay_with_bindings"]


def replay_with_bindings(
    model: TaggedPOWL,
    *,
    chooser: Chooser,
    repeat_decider: RepeatDecider,
    action_bindings: Mapping[str, Callable[[TaggedPOWL], Any]] | None = None,
    recorder: EvidenceRecorder | None = None,
    max_steps: int = _DEFAULT_MAX_STEPS,
    max_workers: int | None = None,
) -> tuple[ExecutionStep, ...]:
    """Real replay of ``model`` via :func:`replay_concurrent`, invoking any
    matching ``action_bindings`` callable for each real fired step and
    recording every real fired step's outcome via ``recorder``.

    Steps, matching the real (a)-(e) discipline named in this module's own
    docstring:

    (a) Drive ``replay_concurrent`` with a real ``on_fire`` callback that
        merely accumulates each real fired step, in real deterministic
        order, as it arrives (no binding is invoked from inside ``on_fire``
        itself -- this module deliberately defers all binding invocation
        until after the whole structural replay has completed, even though
        the engine's own ``on_fire`` now fires incrementally per real
        generation-merge/individual fire; see this module's own docstring
        for why).
    (b) Once ``replay_concurrent`` returns, look up
        ``action_bindings.get(step.node.label)`` for every accumulated step
        and invoke every match CONCURRENTLY in a real
        ``ThreadPoolExecutor`` sized to the number of matched steps (or
        ``max_workers`` if given) -- results and exceptions collected per
        index, never reported from the worker thread itself.
    (c) Call ``recorder.record(...)`` sequentially, once for EVERY real
        fired step (bound or not, success or error), in real deterministic
        fire order, if a ``recorder`` was supplied.
    (d) If any binding raised, re-raise the FIRST one (in that same
        deterministic fire order) -- but only AFTER step (c) has finished
        recording every step. A binding's exception is re-raised as-is
        (not wrapped) -- callers see the real exception the binding itself
        raised.

    Unbound labels (no entry in ``action_bindings``, or ``action_bindings``
    is ``None``/empty) are still real fired steps: they get no callable
    invocation, but ``recorder.record`` still sees them, with an
    ``{"status": "unbound"}`` outcome, so an evidence trail is complete
    over every real fired step, not only the bound ones.
    """
    fired: list[ExecutionStep] = []

    def _on_fire(step: ExecutionStep) -> None:
        # (a) Pure accumulation. on_fire now runs incrementally, per real
        # generation-merge/individual fire, always on the calling thread, in
        # real deterministic order -- but this module still deliberately
        # defers all binding invocation until replay_concurrent returns and
        # `fired` holds the whole trace (see module docstring for why).
        fired.append(step)

    replay_concurrent(
        model,
        chooser=chooser,
        repeat_decider=repeat_decider,
        on_fire=_on_fire,
        max_steps=max_steps,
        max_workers=max_workers,
    )

    bindings = action_bindings or {}
    bound_indices = [
        idx for idx, step in enumerate(fired) if step.node.label in bindings
    ]

    results: list[Any] = [None] * len(fired)
    errors: list[BaseException | None] = [None] * len(fired)

    if bound_indices:
        # (b) Real concurrent invocation of every matched binding.
        pool_size = max_workers if max_workers is not None else len(bound_indices)
        pool_size = max(1, pool_size)  # never construct a 0-worker pool

        def _invoke(idx: int) -> None:
            step = fired[idx]
            binding = bindings[step.node.label]
            try:
                results[idx] = binding(step.node)
            except Exception as exc:  # noqa: BLE001 -- deliberately broad: any
                # real exception a caller's binding raises must be captured
                # here (never lost to a worker thread) and re-raised later,
                # in step (d), from the calling thread instead.
                errors[idx] = exc

        with ThreadPoolExecutor(max_workers=pool_size) as pool:
            futures = [pool.submit(_invoke, idx) for idx in bound_indices]
            for future in futures:
                future.result()  # surface any non-captured exception immediately

    # (c) Sequential recording, in real deterministic fire order, for
    # EVERY real fired step -- bound or not.
    bound_index_set = set(bound_indices)
    first_error: BaseException | None = None
    for idx, step in enumerate(fired):
        if idx not in bound_index_set:
            outcome: Mapping[str, Any] = {"status": "unbound"}
        elif errors[idx] is not None:
            outcome = {"status": "error", "error": errors[idx]}
            if first_error is None:
                first_error = errors[idx]
        else:
            outcome = {"status": "success", "result": results[idx]}
        if recorder is not None:
            recorder.record(step.node.label, step.node, outcome)

    # (d) Re-raise the first error, in deterministic fire order, only AFTER
    # every step has been recorded.
    if first_error is not None:
        raise first_error

    return tuple(fired)
