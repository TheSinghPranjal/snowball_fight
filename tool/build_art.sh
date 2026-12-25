#!/bin/sh
# Redraws every picture in the game and converts it to WebP.
# Run from the project root. Needs Flutter and Python with Pillow and numpy.
set -e
export ART_OUT="${ART_OUT:-$PWD/build/art}"
mkdir -p "$ART_OUT"
flutter test tool/art/fighters_test.dart tool/art/scenery_test.dart tool/art/icons_test.dart
python3 tool/nature_art.py "$ART_OUT"
python3 tool/pack_art.py "$ART_OUT"
