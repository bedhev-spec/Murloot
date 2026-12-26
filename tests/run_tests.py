"""Run the addon specs with Fengari, then the checks written in Python."""

from pathlib import Path
import shutil
import subprocess
import sys


ROOT = Path(__file__).resolve().parents[1]
RUNNER = ROOT / 'node_modules/fengari-node-cli/src/lua-cli.js'
node = shutil.which('node')
if not node or not RUNNER.is_file():
    sys.exit('Node.js and Fengari are required. Run npm ci first.')

specs = sorted((ROOT / 'tests').glob('*_spec.lua'))
if not specs:
    sys.exit('No spec found')
for spec in specs:
    result = subprocess.run([node, str(RUNNER), str(spec)], cwd=ROOT, capture_output=True,
                            encoding='utf-8', errors='replace', timeout=300)
    # A spec prints "ok" as its last line, only when it reached its end.
    if result.returncode or result.stderr.strip() or result.stdout.splitlines()[-1:] != ['ok']:
        sys.exit(f'{spec.name} failed\n{result.stdout}{result.stderr}')
    print(f'{spec.name}: ok', flush=True)

for check in sorted((ROOT / 'tests').glob('*_test.py')):
    subprocess.run([sys.executable, str(check)], check=True)
