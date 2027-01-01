#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
work=$(mktemp -d)
trap 'rm -f "$work/check"; rmdir "$work"' EXIT
swiftc Core.swift tests.swift -o "$work/check"
"$work/check"
app=RayLens.app/Contents/MacOS/RayLens
"$app" --verify
"$app" --locate Preview.png Margen | python3 -c 'import json,sys; boxes=json.load(sys.stdin);assert any(b[0]>0.6 and b[1]<0.6 for b in boxes);print("PASS CLI location",boxes)'
codesign --verify --strict RayLens.app
