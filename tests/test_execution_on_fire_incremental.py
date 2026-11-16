"""Real tests proving replay_concurrent's on_fire is genuinely incremental
-- invoked per real generation-merge (concurrent PartialOrder rounds) or
per real individual fire (everything else), DURING the walk, always on the
calling thread, never buffered until the whole replay returns.

No mocks: every test drives a real TaggedPOWL model through the real
replay_concurrent()/replay() engine and asserts on real timestamps
(time.monotonic()), real thread identities (threading.get_ident()), and the
real returned ExecutionStep trace.

Delay-injection technique reused from tests/test_execution_concurrent.py:
repeat_decider is a real, already-existing external-decision extension
point that the engine genuinely invokes from whichever thread is executing
the node in question. A branch built with max_freq=2 gets one real
repeat_decider consultation after its body fires once (min_freq=1 already
met, room left under max_freq=2) -- a real hook for injecting a real
time.sleep on the real firing thread, with no new engine mechanism.
"""

from __future__ import annotations

import threading
import time

from powl.execution import ExecutionStep, replay, replay_concurrent
from powl.objects.tagged_powl.activity import Activity
from powl.objects.tagged_powl.partial_order import PartialOrder


def _labels(steps: tuple[ExecutionStep, ...]) -> tuple[str | None, ...]:
    return tuple(step.node.label for step in steps)


def _first_only_chooser(node, options):
    return options[0]


def _never_repeat(node, completed):
    return False


def _make_delayed_branch(name: str) -> PartialOrder:
    """Two real sequential activities, wrapped so the branch node itself
    (max_freq=2, min_freq=1) gets one real repeat_decider consultation
    after its body fires once -- the real hook used to inject delay."""
    a0 = Activity(label=f"{name}-0")
    a1 = Activity(label=f"{name}-1")
    return PartialOrder(nodes=[a0, a1], edges=[(a0, a1)], min_freq=1, max_freq=2)


def _delaying_repeat_decider(delay_s: float, delayed_nodes: set[int]):
    """Sleeps for delay_s real seconds exactly once per node whose id() is
    in delayed_nodes, then refuses to repeat. Never repeats (or sleeps) for
    any other node."""

    def decider(node, completed):
        if completed != 1:
            return False
        if id(node) in delayed_nodes:
            time.sleep(delay_s)
        return False

    return decider


def test_gen1_on_fire_fires_during_the_call_not_after_it_returns():
    # PartialOrder with 3 real sequential generations:
    #   gen 1: two independent branches, each 2 activities long, each with
    #          a real artificial delay injected on its own firing path.
    #   gen 2: one more activity depending on both gen-1 branches (a real
    #          DAG edge from every gen-1 branch node into it).
    #   gen 3: a further branch, itself real-delayed, depending on gen 2 --
    #          included purely so the whole replay's wall-clock duration is
    #          measurably LONGER than gen 1's own delay, giving a real,
    #          decisive gap between "gen 1 finished" and "the whole call
    #          returned" to assert against.
    b0 = _make_delayed_branch("b0")
    b1 = _make_delayed_branch("b1")
    gen2 = Activity(label="gen2")
    b2 = _make_delayed_branch("b2")
    model = PartialOrder(
        nodes=[b0, b1, gen2, b2],
        edges=[(b0, gen2), (b1, gen2), (gen2, b2)],
    )

    delay_s = 0.15
    decider = _delaying_repeat_decider(delay_s, {id(b0), id(b1), id(b2)})

    fire_log: list[tuple[str, float]] = []
    log_lock = threading.Lock()

    def on_fire(step: ExecutionStep) -> None:
        with log_lock:
            fire_log.append((step.node.label, time.monotonic()))

    start_ts = time.monotonic()
    steps = replay_concurrent(
        model,
        chooser=_first_only_chooser,
        repeat_decider=decider,
        on_fire=on_fire,
    )
    post_return_ts = time.monotonic()

    # Regression: full trace is still generation-then-node-index
    # deterministic, unaffected by the on_fire change.
    assert _labels(steps) == ("b0-0", "b0-1", "b1-0", "b1-1", "gen2", "b2-0", "b2-1")
    assert [label for label, _ in fire_log] == list(_labels(steps))

    gen1_timestamps = [ts for label, ts in fire_log if label in ("b0-0", "b0-1", "b1-0", "b1-1")]
    gen2_timestamp = next(ts for label, ts in fire_log if label == "gen2")

    # gen 1's on_fire calls all precede gen 2's, which precedes gen 3's --
    # real ordering, unaffected by the change.
    assert max(gen1_timestamps) <= gen2_timestamp

    # The whole replay spans roughly 2 real delay_s waits (gen 1's, then
    # gen 3's, run sequentially since gen 3 depends on gen 2 which depends
    # on gen 1) -- a real, decisive gap versus a single delay_s.
    assert post_return_ts - start_ts > delay_s * 1.5

    # The core provable claim: gen 1's on_fire timestamps happened DURING
    # the replay_concurrent() call, close to gen 1's own real completion
    # (~delay_s after start), not buffered until the whole replay (which
    # also waits out gen 3's own delay_s) returned. Generous margin: gen
    # 1's timestamps must land within delay_s*1.5 of start_ts -- well
    # before gen 3's delay has even begun, let alone finished.
    assert max(gen1_timestamps) - start_ts < delay_s * 1.5
    # And a real, measurable margin before the call's own return -- proving
    # on_fire fired DURING the call, not after: at least roughly gen 3's
    # own delay_s before post_return_ts.
    assert post_return_ts - max(gen1_timestamps) > delay_s * 0.5


def test_on_fire_never_invoked_from_a_worker_thread():
    b0 = _make_delayed_branch("b0")
    b1 = _make_delayed_branch("b1")
    b2 = _make_delayed_branch("b2")
    model = PartialOrder(nodes=[b0, b1, b2], edges=[])

    decider = _delaying_repeat_decider(0.05, {id(b0), id(b1), id(b2)})

    calling_thread = threading.get_ident()
    thread_idents_seen: set[int] = set()
    log_lock = threading.Lock()

    def on_fire(step: ExecutionStep) -> None:
        with log_lock:
            thread_idents_seen.add(threading.get_ident())

    steps = replay_concurrent(
        model,
        chooser=_first_only_chooser,
        repeat_decider=decider,
        on_fire=on_fire,
    )

    assert len(steps) == 6  # 3 branches * 2 activities each
    assert thread_idents_seen == {calling_thread}


def test_final_trace_order_unchanged_generation_then_node_index():
    # Regression check against tests/test_execution_concurrent.py's own
    # established ordering guarantee for replay_concurrent.
    b0 = _make_delayed_branch("b0")
    b1 = _make_delayed_branch("b1")
    gen2 = Activity(label="gen2")
    model = PartialOrder(nodes=[b0, b1, gen2], edges=[(b0, gen2), (b1, gen2)])

    steps_no_hook = replay_concurrent(
        model, chooser=_first_only_chooser, repeat_decider=_never_repeat
    )
    fired: list[str] = []
    steps_with_hook = replay_concurrent(
        model,
        chooser=_first_only_chooser,
        repeat_decider=_never_repeat,
        on_fire=lambda step: fired.append(step.node.label),
    )

    assert steps_no_hook == steps_with_hook
    assert _labels(steps_with_hook) == ("b0-0", "b0-1", "b1-0", "b1-1", "gen2")
    assert tuple(fired) == _labels(steps_with_hook)


def test_replay_is_completely_unaffected_no_on_fire_parameter():
    import inspect

    sig = inspect.signature(replay)
    assert "on_fire" not in sig.parameters

    a = Activity(label="a")
    b = Activity(label="b")
    model = PartialOrder(nodes=[a, b], edges=[(a, b)])
    steps = replay(model, chooser=_first_only_chooser, repeat_decider=_never_repeat)
    assert _labels(steps) == ("a", "b")
