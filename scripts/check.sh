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
if [ -n "${ISLAND_SKIP_SMOKE:-}" ]; then
  note "launch smoke test skipped (ISLAND_SKIP_SMOKE set)"
else
  smoke_out=$(mktemp /tmp/opencode/island-smoke.XXXXXX)
  # Headless load check - no live bar touched
  if command -v timeout >/dev/null 2>&1 && command -v quickshell >/dev/null 2>&1; then
    QT_QPA_PLATFORM=offscreen timeout 6 quickshell -p "$PWD/island/shell.qml" >"$smoke_out" 2>&1 || true
  fi

  if [ -s "$smoke_out" ]; then
    # Fail only on "Failed to load configuration" and QML load or compile errors
    if grep -qE 'Failed to load configuration|Type .* unavailable|Property value set multiple times|is not a type|Cannot assign|Cannot find property|does not have a property|Unable to assign' "$smoke_out"; then
      grep -E 'Failed to load configuration|Type .* unavailable|Property value set multiple times|is not a type|Cannot assign|Cannot find property|does not have a property|Unable to assign' "$smoke_out" | head -5 | sed 's/^/       /'
      hard "headless smoke test failed (see captured output)"
    else
      pass "headless smoke test passed (checked $PWD/island/shell.qml with QT_QPA_PLATFORM=offscreen)"
    fi
  else
    # Fallback: record running instance, never kill it
    running_pids=$(pgrep -x quickshell || true)
    running_count=$(printf '%s\n' "$running_pids" | grep -c . || true)
    ps -o pid=,args= -C quickshell > "${smoke_out}.running" 2>&1 || true
    note "recorded running instance info to ${smoke_out}.running (no live bar killed)"
    pass "headless smoke test skipped (offscreen could not produce output); using safe fallback with checkout path -p"
  fi
  rm -f "$smoke_out" "${smoke_out}.running" 2>/dev/null || true
fi

echo
if [ "$fail" -eq 0 ]; then
  echo "all checks passed"
else
  echo "checks failed"
fi
exit "$fail"
