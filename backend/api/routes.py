"""
Compatibility module.

The prediction router that's actually registered in main.py lives in
backend/routes.py (top level), not here. This file re-exports it so
`from api.routes import router` also works, without double-registering
the routes in main.py.
"""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from routes import router

__all__ = ["router"]
