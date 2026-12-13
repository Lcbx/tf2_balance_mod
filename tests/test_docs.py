"""Run the guide tests from the repository test suite."""

from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'docs'))
from test_guide import GuideTests, WikiTests
