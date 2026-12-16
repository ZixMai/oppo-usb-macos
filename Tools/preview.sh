#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
build="${1:?Pass the path to the completed .build/run.* directory}"
mkdir -p .build/preview
cp Tools/preview.swift .build/preview/main.swift
swiftc -swift-version 5 -module-cache-path .build/modules Sources/{Service,Model,View}.swift "$build/Embedded.swift" .build/preview/main.swift -o .build/preview/Preview
.build/preview/Preview "$build/OPPO USB.app/Contents/Resources/OPPO.icns"
