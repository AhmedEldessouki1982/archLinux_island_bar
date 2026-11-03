#!/usr/bin/env bash
# Island's offline gate. Everything here runs without a compositor, so it is
# safe to run before a commit and in CI.
set -uo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root" || exit 1

fail=0
hard() { printf '  \033[31mFAIL\033[0m %s\n' "$1"; fail=1; }
pass() { printf '  \033[32mok\033[0m   %s\n' "$1"; }
note() { printf '  \033[90m..\033[0m   %s\n' "$1"; }

mapfile -t qml_files < <(find island -name '*.qml' | sort)
mapfile -t design_files < <(
  find island -name '*.qml' \
    ! -path 'island/config/Theme.qml' \
    ! -path 'island/config/Config.qml' \
    | sort
)

echo "Island checks ($root)"

# --- 1. syntax / type check ---------------------------------------------------
lint=""
for candidate in "${QMLINT:-}" qmllint6 /usr/lib/qt6/bin/qmllint; do
  [ -n "$candidate" ] || continue
  command -v "$candidate" >/dev/null 2>&1 || continue
  version=$("$candidate" --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+' | head -1)
  case "$version" in 6.*) lint=$candidate; break ;; esac
done

if [ -z "$lint" ]; then
  hard "qmllint 6 not found (set QMLINT=/path/to/qmllint)"
else
  lint_out=$("$lint" --version >/dev/null 2>&1; for f in "${qml_files[@]}"; do "$lint" "$f" 2>&1; done)
  lint_errors=$(printf '%s\n' "$lint_out" | grep -c '^Error')
  lint_warnings=$(printf '%s\n' "$lint_out" | grep -c '^Warning')
  if [ "$lint_errors" -gt 0 ]; then
    printf '%s\n' "$lint_out" | grep '^Error' | sed 's/^/       /'
    hard "qmllint reported $lint_errors error(s)"
  else
    pass "qmllint: no errors ($lint_warnings warnings, non-fatal)"
  fi
fi

# --- 2. palette lives in Theme.qml only --------------------------------------
if hits=$(grep -rnE '#[0-9a-fA-F]{3,8}\b' "${design_files[@]}" 2>/dev/null); then
  printf '%s\n' "$hits" | sed 's/^/       /'
  hard "hex colour outside config/Theme.qml"
else
  pass "no hex colours outside config/Theme.qml"
fi

# --- 3. type sizes come from the four Txt variants ---------------------------
if hits=$(grep -rnE 'pixelSize:[[:space:]]*[0-9]' "${design_files[@]}" 2>/dev/null); then
  printf '%s\n' "$hits" | sed 's/^/       /'
  hard "literal pixelSize outside Theme.qml (use Txt variants or Theme tokens)"
else
  pass "no literal pixelSize outside Theme.qml"
fi

if hits=$(grep -rnE '^[[:space:]]*Text \{' island --include='*.qml' \
          | grep -v 'island/components/Txt.qml' 2>/dev/null); then
  printf '%s\n' "$hits" | sed 's/^/       /'
  hard "raw Text item outside components/Txt.qml"
else
  pass "all text goes through components/Txt.qml"
fi

# --- 4. no always-on animation or effect layers ------------------------------
if hits=$(grep -rn 'Animation\.Infinite' island --include='*.qml' 2>/dev/null); then
  printf '%s\n' "$hits" | sed 's/^/       /'
  hard "Animation.Infinite (the idle bar must be able to reach 0% CPU)"
else
  pass "no Animation.Infinite"
fi

if hits=$(grep -rnE 'DropShadow|BoxShadow|FastBlur|layer\.effect|MultiEffect|ShaderEffect' \
          island --include='*.qml' 2>/dev/null); then
  printf '%s\n' "$hits" | sed 's/^/       /'
  hard "shadow / effect API (design is flat fills only)"
else
  pass "no shadow or effect layers"
fi

# --- 5. the health panel stays tickless --------------------------------------
if hits=$(grep -nE '^[[:space:]]*Timer \{' island/modules/HealthPanel.qml 2>/dev/null); then
  printf '%s\n' "$hits" | sed 's/^/       /'
  hard "Timer inside modules/HealthPanel.qml (clock must use SystemClock)"
else
  pass "health panel has no Timer"
fi

# --- 6. nothing personal is hardcoded in the design system -------------------
for token in diskMounts preferredScreens; do
  if grep -qE "^[[:space:]]*(readonly )?property .*$token" island/config/Theme.qml 2>/dev/null; then
    hard "Theme.qml defines $token (belongs in config/Config.qml)"
  fi
done
[ "$fail" -eq 0 ] && pass "personal settings live in config/Config.qml"

# --- 7. launch smoke test ------------------------------------------------------
live_pids_before=$(pgrep -x quickshell || true)
live_count_before=$(printf '%s\n' "$live_pids_before" | grep -c . || true)

if [ -n "${ISLAND_SKIP_SMOKE:-}" ]; then
  note "launch smoke test skipped (ISLAND_SKIP_SMOKE set)"
elif [ -z "${WAYLAND_DISPLAY:-}" ]; then
  note "launch smoke test skipped (no WAYLAND_DISPLAY; layer-shell needs a compositor)"
elif ! command -v hyprctl >/dev/null 2>&1 || ! hyprctl -j monitors >/dev/null 2>&1; then
  note "launch smoke test skipped (hyprctl cannot reach the compositor; layer-shell needs a compositor)"
else
  out=$(mktemp /tmp/opencode/island-smoke.XXXXXX)
  note "starting second instance of checkout with quickshell -p \"$PWD/island/shell.qml\" (not touching live bar)"
  setsid quickshell -p "$PWD/island/shell.qml" >"$out" 2>&1 &
  pid=$!
  loaded=0
  failed=0
  for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
    if [ -f "$out" ]; then
      if grep -q "Configuration Loaded" "$out" 2>/dev/null; then
        loaded=1
        break
      fi
      # check for load failures
      if tr -d '\r' < "$out" | sed 's/\x1b\[[0-9;]*[mK]//g' | grep -qE 'Failed to load configuration|Type .* unavailable|Property value set multiple times|is not a type|Cannot assign|Cannot find property|does not have a property|Unable to assign|No such file or directory.*\.qml'; then
        failed=1
        break
      fi
    fi
    sleep 0.5
  done
  # stop only that PID
  if kill -0 "$pid" 2>/dev/null; then
    kill "$pid" 2>/dev/null || true
    for i in 1 2 3 4 5 6; do
      kill -0 "$pid" 2>/dev/null || break
      sleep 0.5
    done
    if kill -0 "$pid" 2>/dev/null; then
      kill -KILL "$pid" 2>/dev/null || true
      sleep 0.5
    fi
  fi
  wait "$pid" 2>/dev/null || true

  # read captured output only
  clean_out=$(tr -d '\r' < "$out" | sed 's/\x1b\[[0-9;]*[mK]//g')
  # check failure lines (but ignore notification warn)
  fail_lines=$(printf '%s\n' "$clean_out" | grep -v 'Could not register notification server' | grep -E 'Failed to load configuration|Type .* unavailable|Property value set multiple times|is not a type|Cannot assign|Cannot find property|does not have a property|Unable to assign|No such file or directory.*\.qml' || true)

  if [ -n "$fail_lines" ]; then
    printf '%s\n' "$fail_lines" | head -5 | sed 's/^/       /'
    hard "launch smoke test: load/compile error in second instance (checkout $PWD/island/shell.qml)"
  elif [ "$loaded" -ne 1 ]; then
    hard "launch smoke test: neither 'Configuration Loaded' nor load failure appeared within 10 seconds (hang/failure)"
  else
    pass "launch smoke test passed (second instance started with setsid quickshell -p \"$PWD/island/shell.qml\", captured output only, only that PID killed)"
  fi

  rm -f "$out" 2>/dev/null || true
fi

live_pids_after=$(pgrep -x quickshell || true)
live_count_after=$(printf '%s\n' "$live_pids_after" | grep -c . || true)
note "live PIDs before: $(echo $live_pids_before | tr '\n' ' ') | after: $(echo $live_pids_after | tr '\n' ' ')"

echo
if [ "$fail" -eq 0 ]; then
  echo "all checks passed"
else
  echo "checks failed"
fi
exit "$fail"
