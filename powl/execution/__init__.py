"""Real execution engine for TaggedPOWL models -- see :mod:`powl.execution.engine`."""

from __future__ import annotations

from .conformance import ConformanceResult, check_conformance
from .engine import (
    Chooser,
    ExecutionRefusal,
    ExecutionStep,
    RepeatDecider,
    enabled,
    is_final,
    replay,
    replay_concurrent,
)
from .marking import Marking
from .phases import PhaseBoundary, phase_boundaries
from .refusals import PowlRefusal

__all__ = [
    "Chooser",
    "ConformanceResult",
    "ExecutionRefusal",
    "ExecutionStep",
    "Marking",
    "PhaseBoundary",
    "PowlRefusal",
    "RepeatDecider",
    "check_conformance",
    "enabled",
    "is_final",
    "phase_boundaries",
    "replay",
    "replay_concurrent",
]
