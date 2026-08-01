"""
Compatibility module for image preprocessing.

The actual transform pipeline lives in transforms.py (used by inference.py
via the training.datasets.transforms shim). This module re-exports the
same functions under the "preprocess" name in case other code/scripts
expect to import from here.
"""

from transforms import get_train_transforms, get_val_transforms

__all__ = ["get_train_transforms", "get_val_transforms"]
