#!/bin/bash
# End-to-end test against the real agents. Needs: tmux, claude, codex, opencode, pi on PATH,
# and Accessibility for the terminal you run this from. Don't touch keyboard/mouse while it runs (~4 min).
# Usage: ./test-e2e.command [claude codex opencode pi]
set -euo pipefail
cd "$(dirname "$0")"
AGENTS=("${@:-claude codex opencode pi}"); AGENTS=(${AGENTS[@]})
mkdir -p /tmp/cptest && cd /tmp/cptest && { [ -d .git ] || git init -q; } && echo "# cptest" > README.md && cd - >/dev/null

for a in "${AGENTS[@]}"; do
  tmux kill-session -t "cp-$a" 2>/dev/null || true
  tmux new-session -d -s "cp-$a" -x 120 -y 40 -c /tmp/cptest "$a"
done
tmux set -g set-titles on; tmux set -g set-titles-string "cptest #S"; tmux set -g escape-time 10; tmux set -g extended-keys on
echo "Starting agents…"; sleep 10
# First-run prompts (folder trust, model notices) are answered here, not by the controller.
for a in "${AGENTS[@]}"; do
  s=$(tmux capture-pane -p -t "cp-$a")
  if grep -q "trust this folder" <<<"$s"; then tmux send-keys -t "cp-$a" Down Enter; sleep 4; fi
  if grep -q "Trust and continue" <<<"$s"; then tmux send-keys -t "cp-$a" Enter; sleep 4; fi
  s=$(tmux capture-pane -p -t "cp-$a"); if grep -q "Use existing model" <<<"$s"; then tmux send-keys -t "cp-$a" Down Enter; sleep 3; fi
done

mkdir -p /tmp/cptest-build; cp Tests/Simulate.swift /tmp/cptest-build/main.swift   # top-level code must live in main.swift
# The simulator links the same Phonon-2 build as the app; run ./build.command first.
[ -d build/CodePad.app/Contents/Resources/Phonon-2 ] || ./build.command
SDK=$(xcrun --sdk macosx --show-sdk-path); PH=vendor/phonon-coreml; TDT=$PH/Binaries/PhononTDT.xcframework/macos-arm64_x86_64; M=/tmp/cptest-build/mods
mkdir -p $M && xcrun swiftc -swift-version 5 -O -sdk "$SDK" -target "$(uname -m)-apple-macos15.0" -parse-as-library -emit-library -static \
  -module-name PhononCoreML -emit-module -emit-module-path $M/PhononCoreML.swiftmodule -Xcc -DACCELERATE_NEW_LAPACK -I $TDT/Headers $PH/Sources/PhononCoreML/*.swift -o $M/libPhononCoreML.a
xcrun swiftc -swift-version 5 -sdk "$SDK" -target "$(uname -m)-apple-macos15.0" -D SIMULATE $(ls Sources/*.swift | grep -v Main.swift) /tmp/cptest-build/main.swift \
  -I $M -I $TDT/Headers -L $M -L $TDT -lPhononCoreML -lPhononTDT -lc++ -o /tmp/cptest-build/simulate
ln -sfn "$PWD/build/CodePad.app/Contents/Resources/Phonon-2" /tmp/cptest-build/Phonon-2   # Bundle.main = the binary's folder
status=0; /tmp/cptest-build/simulate "${AGENTS[@]}" || status=$?
for a in "${AGENTS[@]}"; do tmux kill-session -t "cp-$a" 2>/dev/null || true; done
sleep 1; /tmp/cptest-build/simulate --cleanup
exit $status
