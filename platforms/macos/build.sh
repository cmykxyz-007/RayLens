#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
b=RayLens.app/Contents
mkdir -p "$b/MacOS"
cp Info.plist "$b/Info.plist"
swiftc -swift-version 5 -target arm64-apple-macosx15.0 Core.swift main.swift -o "$b/MacOS/RayLens"
codesign --force --sign - RayLens.app
bash smoke.sh
