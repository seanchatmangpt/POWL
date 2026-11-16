"""Real tests for powl.execution.phases.phase_boundaries and
replay_concurrent's on_phase_complete.

No mocks: every model is a real TaggedPOWL structure, every assertion is on
real PhaseBoundary objects returned or observed from a real replay_concurrent()
call, real thread identities (threading.get_ident()), and a real shared
event log both on_fire and on_phase_complete append to.
"""

from __future__ import annotations

import threading

from powl.execution import ExecutionStep, PhaseBoundary, phase_boundaries, replay_concurrent
from powl.objects.tagged_powl.activity import Activity
from powl.objects.tagged_powl.base import TaggedPOWL
from powl.objects.tagged_powl.builders import sequence, xor
from powl.objects.tagged_powl.partial_order import PartialOrder

from test_execution_paper_examples import _build_production_subprocess


def _first_only_chooser(node, options):
    return options[0]


def _last_only_chooser(node, options):
    return options[-1]


def _prefer_longer_branch_chooser(node, options):
    """Deterministically picks the option that is itself a PartialOrder
    (the longer, multi-activity real path) over a plain Activity, so the
    test does not depend on id()-based tie-breaking inside the engine."""
    for option in options:
        if isinstance(option, PartialOrder):
            return option
    return options[0]


def _never_repeat(node, completed):
    return False


def test_production_subprocess_has_exactly_one_mg_converged_boundary_with_all_four_steps():
    production, _acts = _build_production_subprocess()

    boundaries = phase_boundaries(production)

    assert len(boundaries) == 1
    boundary = boundaries[0]
    assert boundary.node is production
    assert boundary.kind == "MG_CONVERGED"
    assert boundary.steps_through_boundary == 4


def _build_nested_choice_model() -> tuple[PartialOrder, dict[str, Activity]]:
    """PartialOrder([activity_a, xor([activity_b, sequence([c, d])])]) --
    the xor's second branch (c then d) is a real, strictly longer real
    structural path than its first branch (b alone)."""
    a = Activity(label="a")
    b = Activity(label="b")
    c = Activity(label="c")
    d = Activity(label="d")
    branch_cd = sequence([c, d])
    choice = xor([b, branch_cd])
    model = PartialOrder(nodes=[a, choice], edges=[(a, choice)])
    return model, {"a": a, "b": b, "c": c, "d": d, "choice": choice, "model": model}


def test_nested_choice_graph_boundary_precedes_outer_partial_order_boundary_and_reports_min_over_paths():
    model, parts = _build_nested_choice_model()

    boundaries = phase_boundaries(model)

    assert len(boundaries) == 2
    inner, outer = boundaries
    assert inner.node is parts["choice"]
    assert inner.kind == "SM_COMMITTED"
    assert outer.node is model
    assert outer.kind == "MG_CONVERGED"

    # Documented lower-bound behavior: the xor has two real paths -- "b"
    # (1 activity) and "c then d" (2 activities) -- of differing length.
    # phase_boundaries() must report the MINIMUM over these real paths,
    # never a single fabricated number, and this is stated explicitly (not
    # just numerically) in PhaseBoundary's own docstring. steps_through_boundary
    # is cumulative over the WHOLE traversal (real "a" precedes the choice
    # structurally), so the inner boundary's count is "a" (1) plus the
    # shorter "b" path (1) = 2, not the xor's own local 1.
    assert inner.steps_through_boundary == 2
    assert "LOWER BOUND" in PhaseBoundary.__doc__

    # The outer PartialOrder's own MG_CONVERGED count, still cumulative
    # from the top, equals the inner boundary's count exactly here (the
    # xor is the outer PartialOrder's last child), reflecting the same
    # structural lower bound the inner boundary already carries.
    assert outer.steps_through_boundary == inner.steps_through_boundary == 2


def test_on_phase_complete_reports_the_real_actual_path_taken_this_replay_not_the_static_lower_bound():
    model, parts = _build_nested_choice_model()

    static_boundaries = phase_boundaries(model)
    static_inner = static_boundaries[0]  # the xor's own SM_COMMITTED boundary
    assert static_inner.kind == "SM_COMMITTED"
    assert static_inner.node is parts["choice"]
    assert static_inner.steps_through_boundary == 2  # the static, documented lower bound

    live_boundaries: list[PhaseBoundary] = []

    def on_phase_complete(boundary: PhaseBoundary) -> None:
        live_boundaries.append(boundary)

    # Drive the chooser to pick the LONGER real path (c then d, 2
    # activities) instead of the shorter "b" path the static lower bound
    # assumed.
    steps = replay_concurrent(
        model,
        chooser=_prefer_longer_branch_chooser,
        repeat_decider=_never_repeat,
        on_phase_complete=on_phase_complete,
    )

    assert [step.node.label for step in steps] == ["a", "c", "d"]

    live_inner = next(b for b in live_boundaries if b.kind == "SM_COMMITTED")
    assert live_inner.node is parts["choice"]
    # The real, live boundary reflects the real path actually taken this
    # replay -- a, then the longer c/d path -- for a real cumulative count
    # of 3, not the static lower-bound estimate of 2 computed above from
    # phase_boundaries() (which assumed the shorter "b" path).
    assert live_inner.steps_through_boundary == 3
    assert live_inner.steps_through_boundary != static_inner.steps_through_boundary

    live_outer = next(b for b in live_boundaries if b.kind == "MG_CONVERGED")
    assert live_outer.node is model
    assert live_outer.steps_through_boundary == 3  # a, c, d


def test_on_phase_complete_and_on_fire_interleave_in_real_chronological_order():
    model, parts = _build_nested_choice_model()

    event_log: list[tuple[str, str]] = []
    log_lock = threading.Lock()

    def on_fire(step: ExecutionStep) -> None:
        with log_lock:
            event_log.append(("fire", step.node.label))

    def on_phase_complete(boundary: PhaseBoundary) -> None:
        with log_lock:
            tag = (
                "choice"
                if boundary.node is parts["choice"]
                else ("model" if boundary.node is model else "branch_cd")
            )
            event_log.append(("phase", boundary.kind, tag))

    replay_concurrent(
        model,
        chooser=_prefer_longer_branch_chooser,
        repeat_decider=_never_repeat,
        on_fire=on_fire,
        on_phase_complete=on_phase_complete,
    )

    # Real order: a fires (outer PartialOrder's first child), then c and d
    # fire (the chosen, longer xor path -- itself a real nested
    # PartialOrder, sequence([c, d])) each with their own on_fire call,
    # THEN that nested PartialOrder's own MG_CONVERGED boundary, THEN the
    # ChoiceGraph's own SM_COMMITTED boundary (its chosen path -- the
    # nested PartialOrder -- has now really completed), THEN the outer
    # PartialOrder's own MG_CONVERGED boundary (all children, including
    # the xor, are done). Every on_fire for a step inside a phase precedes
    # that phase's own on_phase_complete, real deterministic order.
    assert event_log == [
        ("fire", "a"),
        ("fire", "c"),
        ("fire", "d"),
        ("phase", "MG_CONVERGED", "branch_cd"),
        ("phase", "SM_COMMITTED", "choice"),
        ("phase", "MG_CONVERGED", "model"),
    ]


def test_on_phase_complete_never_invoked_from_a_worker_thread():
    """Two independent branches, each itself PartialOrder([act, xor(...)]),
    run concurrently as a real multi-member topological generation --
    forcing real worker-thread execution of nested PartialOrder/ChoiceGraph
    completions, which on_phase_complete must never be invoked from
    directly (see the local-recording discipline in
    _run_partial_order_concurrent)."""

    def make_branch(name: str) -> tuple[PartialOrder, TaggedPOWL]:
        a = Activity(label=f"{name}-a")
        b = Activity(label=f"{name}-b")
        c = Activity(label=f"{name}-c")
        choice = xor([b, c])
        branch = PartialOrder(nodes=[a, choice], edges=[(a, choice)])
        return branch, choice

    branch0, choice0 = make_branch("br0")
    branch1, choice1 = make_branch("br1")
    model = PartialOrder(nodes=[branch0, branch1], edges=[])

    calling_thread = threading.get_ident()
    thread_idents_seen: set[int] = set()
    boundaries_seen: list[PhaseBoundary] = []
    log_lock = threading.Lock()

    def on_phase_complete(boundary: PhaseBoundary) -> None:
        with log_lock:
            thread_idents_seen.add(threading.get_ident())
            boundaries_seen.append(boundary)

    steps = replay_concurrent(
        model,
        chooser=_first_only_chooser,
        repeat_decider=_never_repeat,
        on_phase_complete=on_phase_complete,
    )

    assert len(steps) == 4  # br0-a, br0-b, br1-a, br1-b (first_only chooser picks b in each xor)
    assert thread_idents_seen == {calling_thread}

    kinds = {b.kind for b in boundaries_seen}
    assert kinds == {"SM_COMMITTED", "MG_CONVERGED"}
    # Two inner ChoiceGraph commits (choice0, choice1) + two branch
    # PartialOrder convergences (branch0, branch1) + the outer model's own
    # convergence = 5 real boundaries.
    assert len(boundaries_seen) == 5
    nodes_seen = {b.node for b in boundaries_seen}
    assert choice0 in nodes_seen and choice1 in nodes_seen
    assert branch0 in nodes_seen and branch1 in nodes_seen
    assert model in nodes_seen

