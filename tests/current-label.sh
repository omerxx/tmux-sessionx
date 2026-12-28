#!/usr/bin/env bash
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/sessionx-test.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
export SESSIONX_TEST_DIR="$TMP"
mkdir "$TMP/bin" "$TMP/options"
cat > "$TMP/bin/tmux" <<'STUB'
#!/usr/bin/env bash
case "$1" in
  set-option) printf '%s' "$4" > "$SESSIONX_TEST_DIR/options/$3" ;;
  show-option) test ! -f "$SESSIONX_TEST_DIR/options/$3" || cat "$SESSIONX_TEST_DIR/options/$3" ;;
  display-message)
    if [[ "${3:-}" == '-t' && "${5:-}" == '#S' ]]; then
      cat "$SESSIONX_TEST_DIR/session-$4"
    elif [[ "${3:-}" == '#S' ]]; then
      cat "$SESSIONX_TEST_DIR/current"
    fi ;;
  list-sessions) printf 'first: 1 windows\nsecond: 1 windows\n' ;;
  bind-key) printf '%s\n' "$@" > "$SESSIONX_TEST_DIR/binding" ;;
esac
STUB
cat > "$TMP/bin/fzf-tmux" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$SESSIONX_TEST_DIR/args"
cat >/dev/null
STUB
chmod +x "$TMP/bin/tmux" "$TMP/bin/fzf-tmux"
cp "$TMP/bin/fzf-tmux" "$TMP/bin/fzf"
export PATH="$TMP/bin:$PATH"
: > "$TMP/current"
bash "$ROOT/sessionx.tmux"
grep -F "#{session_id}" "$TMP/binding" >/dev/null
printf 'first' > "$TMP/current"
bash "$ROOT/scripts/sessionx.sh"
grep -Fx 'Current session: "first" ' "$TMP/args" >/dev/null
printf 'second' > "$TMP/current"
bash "$ROOT/scripts/sessionx.sh"
grep -Fx 'Current session: "second" ' "$TMP/args" >/dev/null
printf 'first' > "$TMP/session-\$0"
bash "$ROOT/scripts/sessionx.sh" '$0'
grep -Fx 'Current session: "first" ' "$TMP/args" >/dev/null
printf 'on' > "$TMP/options/@sessionx-fzf-builtin-tmux"
bash "$ROOT/sessionx.tmux"
printf 'project space' > "$TMP/current"
bash "$ROOT/scripts/sessionx.sh"
grep -Fx 'Current session: "project space" ' "$TMP/args" >/dev/null
printf 'on' > "$TMP/options/@sessionx-legacy-fzf-support"
bash "$ROOT/sessionx.tmux"
bash "$ROOT/scripts/sessionx.sh"
if grep -Fx -- '--border-label' "$TMP/args" >/dev/null; then
  echo 'legacy mode unexpectedly set a border label' >&2
  exit 1
fi
printf 'session labels update and legacy mode remains label-free\n'
