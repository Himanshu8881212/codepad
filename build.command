#!/bin/bash
# Tests, builds, signs (ad hoc) and packages CodePad.app + CodePad-<version>.dmg into ./build
set -euo pipefail
cd "$(dirname "$0")"
xcrun --find swiftc >/dev/null 2>&1 || { echo "Install Command Line Tools: xcode-select --install"; exit 1; }
VERSION=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Info.plist)
SDK=$(xcrun --sdk macosx --show-sdk-path); TARGET="$(uname -m)-apple-macos15.0"
FLAGS=(-swift-version 5 -sdk "$SDK" -target "$TARGET")
PH=vendor/phonon-coreml; TDT=$PH/Binaries/PhononTDT.xcframework/macos-arm64_x86_64; MODEL=vendor/Phonon-2-CoreML
OUT=build; MODS=$OUT/mods; rm -rf "$OUT"; mkdir -p "$MODS"

echo "› Tests"
xcrun swiftc "${FLAGS[@]}" Sources/InputCore.swift Tests/CoreTests.swift -o "$OUT/tests" && "$OUT/tests"

echo "› Phonon-2 library"
W="$MODEL/Phonon-2.mlpackage/Data/com.apple.CoreML/weights/weight.bin"
[ -f "$W" ] || { echo "  downloading Phonon-2 weights (314 MB, once)"; mkdir -p "$(dirname "$W")"
  curl -fL --retry 3 -o "$W" "https://huggingface.co/FermionResearch/Phonon-2-CoreML/resolve/main/Phonon-2.mlpackage/Data/com.apple.CoreML/weights/weight.bin"; }
(cd "$MODEL" && shasum -a 256 -c --quiet SHA256SUMS --ignore-missing)
xcrun swiftc "${FLAGS[@]}" -O -parse-as-library -emit-library -static -module-name PhononCoreML \
  -emit-module -emit-module-path "$MODS/PhononCoreML.swiftmodule" -Xcc -DACCELERATE_NEW_LAPACK -I "$TDT/Headers" $PH/Sources/PhononCoreML/*.swift -o "$MODS/libPhononCoreML.a"
LINK=(-I "$MODS" -I "$TDT/Headers" -L "$MODS" -L "$TDT" -lPhononCoreML -lPhononTDT -lc++)

echo "› App"
APP="$OUT/CodePad.app"; RES="$APP/Contents/Resources"; mkdir -p "$APP/Contents/MacOS" "$RES/Phonon-2"
cp Info.plist "$APP/Contents/"; cp Resources/AppIcon.icns "$RES/"
xcrun swiftc "${FLAGS[@]}" -O Sources/*.swift "${LINK[@]}" -o "$APP/Contents/MacOS/CodePad"

echo "› Menu-bar panel layout, every state"
xcrun swiftc "${FLAGS[@]}" -parse-as-library $(ls Sources/*.swift | grep -v /Main.swift) Tests/PanelLayout.swift "${LINK[@]}" -o "$OUT/panel-layout"
"$OUT/panel-layout" ${PANEL_PNG:-}

echo "› Voice model (precompiled, so the app never compiles it)"
cp "$MODEL"/{manifest.json,decoder.bin,LICENSE-WEIGHTS-CC-BY-4.0.txt,NOTICE} "$RES/Phonon-2/"
xcrun swiftc "${FLAGS[@]}" Tools/CompileModel.swift -o "$OUT/compile-model"
"$OUT/compile-model" "$MODEL/Phonon-2.mlpackage" "$RES/Phonon-2/Phonon-2.mlmodelc"
cp "$PH/LICENSE" "$RES/Phonon-2/LICENSE-CODE-Apache-2.0.txt"
# A stable identity keeps macOS's Accessibility and Microphone grants across updates (it tracks the signing
# certificate, not each build's hash). CI signs releases with the project's certificate; local builds are ad hoc.
codesign --force --sign "${CODEPAD_SIGN_IDENTITY:--}" ${CODEPAD_KEYCHAIN:+--keychain "$CODEPAD_KEYCHAIN"} "$APP" && codesign --verify --strict "$APP"
codesign -d -r- "$APP" 2>&1 | grep designated

echo "› DMG"
STAGE="$OUT/dmg"; mkdir -p "$STAGE"; cp -R "$APP" "$STAGE/"; ln -s /Applications "$STAGE/Applications"
hdiutil create -quiet -volname "CodePad $VERSION" -srcfolder "$STAGE" -format UDZO "$OUT/CodePad-$VERSION.dmg"
rm -rf "$STAGE" "$OUT/tests" "$OUT/panel-layout" "$OUT/compile-model" "$MODS"
du -sh "$APP" "$OUT/CodePad-$VERSION.dmg"
echo "Done: $PWD/$OUT/CodePad-$VERSION.dmg"
