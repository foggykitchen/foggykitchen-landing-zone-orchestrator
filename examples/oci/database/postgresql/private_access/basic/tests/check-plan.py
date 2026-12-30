"""Check this example against the shared private PostgreSQL contract."""
import runpy
import sys
from pathlib import Path

checker = Path(__file__).resolve().parents[3] / "tests" / "plan.py"
runpy.run_path(str(checker))["check"](sys.argv[1], count=1, reader=False)
