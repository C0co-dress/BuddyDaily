#!/bin/zsh
set -eu
cd "${0:A:h}"
mkdir -p BuddyDaily.app/Contents/MacOS
cp Info.plist BuddyDaily.app/Contents/
swiftc -O -target arm64-apple-macosx12.0 BuddyDaily.swift -o BuddyDaily.app/Contents/MacOS/BuddyDaily
codesign --force --sign - BuddyDaily.app
codesign --verify --strict BuddyDaily.app
BuddyDaily.app/Contents/MacOS/BuddyDaily --test
