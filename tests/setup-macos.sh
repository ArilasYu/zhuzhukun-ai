#!/bin/sh
set -eu
base=$(mktemp -d "${TMPDIR:-/tmp}/e10-test.XXXXXXXX")
trap 'rm -rf "$base"' EXIT
export HOME="$base/new user"
export CODEX_HOME="$HOME/.codex"
export npm_config_prefix="$HOME/npm"
export npm_config_userconfig="$HOME/.npmrc"
export npm_config_cache="$base/cache"
mkdir -p "$npm_config_prefix/bin"
export PATH="$npm_config_prefix//bin:$PATH"
setup() { sh scripts/setup-e10.sh "$@"; }
expect() {
  want=$1; pattern=$2; shift 2
  code=0
  "$@" >"$base/log" 2>&1 || code=$?
  if [ "$code" != "$want" ] || ! grep -F "$pattern" "$base/log"; then
    cat "$base/log"; exit 1
  fi
}
expect 2 'Expected' setup bad
expect 1 '[NEED] E10 CLI' setup Check
expect 0 '[READY]' setup Install
setup Check
e10-cli workflow --help >/dev/null
personal="$CODEX_HOME/skills/zhuzhukun-e10/SKILL.md"
echo 'local-test-marker' >> "$personal"
expect 0 '[READY]' setup Install
grep -F 'local-test-marker' "$personal"
vendor="$CODEX_HOME/skills/weaver-e10-builder"
mv "$vendor/_catalog.md" "$vendor/catalog.saved"
expect 1 '[NEED] weaver-e10-builder' setup Check
expect 2 'before Upgrade' setup Install
expect 0 '[READY]' setup Upgrade
test -f "$CODEX_HOME"/e10-backups/vendor.*/previous/catalog.saved
grep -F 'local-test-marker' "$personal"
mkdir -p "$base/shadow"
printf '#!/bin/sh\nexit 99\n' > "$base/shadow/e10-cli"
chmod +x "$base/shadow/e10-cli"
PATH="$base/shadow:$PATH" expect 2 'Another e10-cli' setup Check
echo 'macOS setup tests passed'
