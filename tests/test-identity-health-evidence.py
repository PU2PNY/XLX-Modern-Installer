#!/usr/bin/env python3
import ast
from pathlib import Path

source = Path(__file__).resolve().parents[1] / 'observability/health/health_monitor.py'
tree = ast.parse(source.read_text(encoding='utf-8'))
node = next(n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name == 'identity_gateway_mismatch_is_unsafe')
namespace = {}
exec(compile(ast.Module(body=[node], type_ignores=[]), str(source), 'exec'), namespace)
check = namespace['identity_gateway_mismatch_is_unsafe']
cases = [
    ('xlxd-station-stream', '', '', False, 'STATION evidence'),
    ('none', 'exata', 'xlxd-log+xml-connection', False, 'exact log/XML connection'),
    ('none', 'exata', '', True, 'origin flag without evidence'),
    ('none', 'log-client', 'xlxd-log-client', True, 'log client alone'),
    ('none', '', 'xlxd-log+xml-connection', True, 'evidence without exact origin'),
]
for source_name, origin, evidence, expected, label in cases:
    actual = check(source_name, origin, evidence)
    if actual is not expected: raise SystemExit(f'FAIL: {label}: expected {expected}, got {actual}')
    print(f'PASS: {label}')
print(f'identity_evidence_cases={len(cases)} failures=0')
