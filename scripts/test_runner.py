#!/usr/bin/env python
"""Test runner for Personal OS backend."""
import os
import sys
import subprocess


def run_tests():
    """Run all tests."""
    os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/backend")
    
    # Run tests with pytest
    cmd = [
        sys.executable, "-m", "pytest",
        "modules/identity/tests/",
        "modules/core/tests/",
        "-v", "--tb=short",
        "--ds=config.settings.testing",
    ]
    
    result = subprocess.run(cmd)
    return result.returncode


if __name__ == "__main__":
    sys.exit(run_tests())
