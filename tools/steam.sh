#!/bin/bash
# Builds what goes to Steam: build/steam/windows and build/steam/linux, without the look-out for updates (Steam does that).
# Then, with the numbers of the app filled into docs/store/steam/app_build.vdf:  steamcmd +login <user> +run_app_build <path>/app_build.vdf +quit
set -e; cd "$(dirname "$0")/.."; rm -rf build/steam/windows build/steam/linux; mkdir -p build/steam/windows build/steam/linux
godot --headless --export-release "Steam Windows" build/steam/windows/Ashwatch.exe > build/steam/windows.log 2>&1 &
godot --headless --export-release "Steam Linux" build/steam/linux/Ashwatch.x86_64 > build/steam/linux.log 2>&1 & wait
for f in windows/Ashwatch.exe linux/Ashwatch.x86_64; do [ -s build/steam/$f ] || { echo "FEHLER: $f"; exit 1; }; done
echo "Steam ok: $(du -sh build/steam | cut -f1)"
