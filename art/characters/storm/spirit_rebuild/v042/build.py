"""Build the companion with the shared v042 pipeline using Blender 5.3 Python."""

from pathlib import Path
from runpy import run_path

shared = Path(__file__).resolve().parents[2] / "rebuild/v042/build.py"
run_path(str(shared), init_globals={"role": "spirit"})
