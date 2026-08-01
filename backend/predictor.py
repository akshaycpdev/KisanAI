"""
Compatibility module.

The real prediction logic lives in inference.py (class Predictor).
This module re-exports it under the "predictor" filename in case other
code/scripts expect to import from here instead of inference.py.
"""

from inference import Predictor

__all__ = ["Predictor"]
