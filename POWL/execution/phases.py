"""Real phase-boundary enumeration for TaggedPOWL models.

Theoretical grounding (Kourani et al., "Hierarchical Decomposition of
Separable Workflow-Nets", Defs. 3.10/3.11, 4.1, 4.4): a separable WF-net
decomposes hierarchically into two structurally dual node kinds --
*marked-graph* (MG) fragments, which by construction contain no internal
choice (all decision logic is hidden/encapsulated below them, Def. 4.1's
conflict-hiding partition), and *state-machine* (SM) fragments, which by
construction contain no internal concurrency (all parallel splits/joins are
hidden below them, Def. 4.4's concurrency-hiding partition). In this repo's
POWL object model that structural duality is realized directly:
``PartialOrder`` is the MG-phase node type (its own children run under a
partial order / DAG, never with a top-level choice of ITS OWN -- any choice
among its children is itself encapsulated inside a nested ``ChoiceGraph``
child), and ``ChoiceGraph`` is the SM-phase node type (control follows
exactly one path start->end at that level, per its own real ``start_nodes``/
``successors`` walk -- see ``_run_choice_graph`` in ``engine.py``; any
concurrency among its own nodes is itself encapsulated inside a nested
``PartialOrder`` child).

A *phase boundary* is the point where control passes from inside one such
node back up to its parent:

* ``MG_CONVERGED`` -- a ``PartialOrder``'s own real completion (every one of
  its children has finished, mirroring the marked-graph join/convergence
  point).
* ``SM_COMMITTED`` -- a ``ChoiceGraph``'s own real completion of the single
  chosen path (the SM fragment has committed to and fully walked exactly one
  path start->end; per Def. 4.4/Algorithm 2, no other path was ever a live
  alternative once a real replay reaches this point).

Below either kind of boundary, the model's own real state is unambiguous:
either an entire MG-phase's children have all converged, or exactly one
SM-phase path has fully committed -- never a partial/ambiguous mix of the
two. This is exactly the "only sound point to observe" property
``on_phase_complete`` (see :func:`powl.execution.engine.replay_concurrent`)
exploits: any observer that only ever samples state at a phase boundary
never sees a torn/partial-choice or partial-convergence snapshot.

``Activity`` leaves contribute no boundary of their own -- only their
composite ``PartialOrder``/``ChoiceGraph`` ancestors do, and only when THAT
ancestor itself completes (matching ``_run_node``'s own real dispatch: an
``Activity`` fires as one real ``ExecutionStep``, nothing more).
"""

from __future__ import annotations

from dataclasses import dataclass

from ..objects.tagged_powl.activity import Activity
from ..objects.tagged_powl.base import TaggedPOWL
from ..objects.tagged_powl.choice_graph import ChoiceGraph
from ..objects.tagged_powl.partial_order import PartialOrder

__all__ = ["PhaseBoundary", "phase_boundaries"]


@dataclass(frozen=True, slots=True)
class PhaseBoundary:
    """One real phase transition point: a ``PartialOrder`` fully converged
    (``kind="MG_CONVERGED"``) or a ``ChoiceGraph``'s chosen path fully
    committed (``kind="SM_COMMITTED"``).

    ``steps_through_boundary`` is the real, cumulative count of
    ``Activity`` fires that occur at-or-before this boundary in a single
    full structural traversal.

    For ``MG_CONVERGED`` this is an exact count: a ``PartialOrder``'s real
    children all run (its own ``min_freq``/``max_freq`` aside, which this
    static function does not attempt to predict -- see below), so the count
    is the real sum over its children's own contributions, unaffected by
    any ``ChoiceGraph`` choice INSIDE it (that choice's own uncertainty is
    already captured, correctly, by that nested ``ChoiceGraph``'s own
    ``SM_COMMITTED`` boundary count, and this function honestly propagates
    that uncertainty upward as a lower bound wherever a ``ChoiceGraph``
    appears in the ancestry).

    For ``SM_COMMITTED`` this is honestly NOT always a single true number:
    which path a ``ChoiceGraph`` actually commits to during a real replay
    is an external (``Chooser``) decision this static function cannot see,
    and different real paths through the same ``ChoiceGraph`` can fire a
    different number of activities. Where a ``ChoiceGraph``'s real paths
    have differing lengths, ``steps_through_boundary`` here reports the
    MINIMUM over all real structural paths start->end -- an explicit,
    documented LOWER BOUND on what a real replay will actually fire through
    that boundary, never a promise of the exact count. The real, exact,
    per-replay count is only ever knowable live, during an actual replay
    (see ``on_phase_complete`` on :func:`~powl.execution.engine.replay_concurrent`,
    which builds a live ``PhaseBoundary`` from the real observed step count
    of the path genuinely taken that run).

    Because ``max_freq``/repeat behavior is also an external
    (``RepeatDecider``) decision this static function cannot see, a node's
    own possible re-firing (looping) is not counted here either --
    ``steps_through_boundary`` reflects exactly one pass through the node's
    body, matching a single, non-repeating structural walk. This is stated
    plainly so the field is never read as a promise about a real replay
    that repeats.
    """

    node: TaggedPOWL
    kind: str  # "MG_CONVERGED" | "SM_COMMITTED"
    steps_through_boundary: int


def _walk(node: TaggedPOWL, prefix: int) -> tuple[int, tuple[PhaseBoundary, ...]]:
    """Real, single-pass structural walk mirroring ``_run_node``'s own
    dispatch order (Activity / PartialOrder / ChoiceGraph). ``prefix`` is
    the real, cumulative activity-fire count already accounted for by
    everything structurally BEFORE ``node`` in the whole traversal from
    the top-level model -- so every returned boundary's
    ``steps_through_boundary`` is a real, whole-traversal-cumulative count
    ("at-or-before this boundary in a single full traversal"), never a
    count local only to ``node``'s own subtree.

    Returns the real cumulative activity-fire count after exactly one pass
    through ``node``'s body (see the ``max_freq`` caveat on
    :class:`PhaseBoundary`), together with every real phase boundary
    crossed inside that one pass, in the real structural (depth-first)
    order they would be crossed.

    For a ``ChoiceGraph`` with multiple real structural paths of differing
    length, the returned count is the MINIMUM over those real paths -- see
    :class:`PhaseBoundary`'s docstring; this is deliberately a documented
    lower bound, not an exact promise.
    """
    if isinstance(node, Activity):
        return prefix + 1, ()

    if isinstance(node, PartialOrder):
        running = prefix
        boundaries: list[PhaseBoundary] = []
        # Real structural order: the model's own real topological_sort(),
        # the same order _run_partial_order fires children in.
        for child in node.topological_sort():
            if not isinstance(child, TaggedPOWL):
                continue
            running, child_boundaries = _walk(child, running)
            boundaries.extend(child_boundaries)
        boundaries.append(
            PhaseBoundary(node=node, kind="MG_CONVERGED", steps_through_boundary=running)
        )
        return running, tuple(boundaries)

    if isinstance(node, ChoiceGraph):
        # Enumerate every real simple structural path start->end (the
        # model is a real DAG of choices plus possible back-edges for
        # do/redo loops; a single non-repeating pass never revisits a
        # node, so simple paths over the real successor relation are the
        # right real object to minimize over).
        starts = tuple(sorted(node.start_nodes(), key=id))
        if not starts:
            # No real start -- nothing to walk; degenerate but honest: an
            # empty ChoiceGraph still converges with no activities of its
            # own fired, at whatever the running cumulative count was.
            return prefix, (
                PhaseBoundary(node=node, kind="SM_COMMITTED", steps_through_boundary=prefix),
            )

        best_total: int | None = None
        best_boundaries: tuple[PhaseBoundary, ...] = ()

        def walk_path(
            current: TaggedPOWL,
            visited: frozenset[TaggedPOWL],
            running: int,
            running_boundaries: tuple[PhaseBoundary, ...],
        ) -> None:
            nonlocal best_total, best_boundaries
            total, boundaries = _walk(current, running)
            all_boundaries = running_boundaries + boundaries
            if node.is_end(current):
                if best_total is None or total < best_total:
                    best_total = total
                    best_boundaries = all_boundaries
            for succ in sorted(node.successors(current), key=id):
                if succ in visited:
                    continue  # never revisit within one non-repeating pass
                walk_path(succ, visited | {current}, total, all_boundaries)

        for start in starts:
            walk_path(start, frozenset(), prefix, ())

        assert best_total is not None  # starts is non-empty, every start is reachable
        boundaries = best_boundaries + (
            PhaseBoundary(node=node, kind="SM_COMMITTED", steps_through_boundary=best_total),
        )
        return best_total, boundaries

    raise TypeError(f"Unsupported TaggedPOWL node type: {type(node).__name__} for {node!r}")


def phase_boundaries(model: TaggedPOWL) -> tuple[PhaseBoundary, ...]:
    """Real, static (pre-execution) enumeration of every phase boundary a
    full replay of ``model`` WOULD cross, in the real structural order a
    depth-first walk mirroring ``_run_node``'s own dispatch order would
    cross them.

    Only ``PartialOrder`` (``MG_CONVERGED``) and ``ChoiceGraph``
    (``SM_COMMITTED``) nodes contribute a boundary; a plain ``Activity``
    contributes none.

    ``steps_through_boundary`` is exact for ``MG_CONVERGED`` boundaries
    (modulo the single-pass/no-repeat caveat below) but is an explicit,
    documented LOWER BOUND for ``SM_COMMITTED`` boundaries whenever the
    underlying ``ChoiceGraph`` has real structural paths of differing
    length -- see :class:`PhaseBoundary` for the full statement of this
    distinction. This function never fabricates a single exact number
    where the model's own structure makes multiple real counts possible;
    the real, exact, per-replay count for an ``SM_COMMITTED`` boundary is
    only knowable live, from an actual replay (see
    ``on_phase_complete`` on
    :func:`~powl.execution.engine.replay_concurrent`).

    This function also does not attempt to model repeat/looping
    (``min_freq``/``max_freq``) at all -- every count here reflects exactly
    one, non-repeating pass through the model, since whether and how many
    times any composite node repeats is itself an external
    (``RepeatDecider``) decision this static function has no way to see.
    """
    _, boundaries = _walk(model, 0)
    return boundaries
