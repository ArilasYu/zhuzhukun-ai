#!/bin/sh
# macOS only. No login or shell profile changes.
set -eu
stop() { echo "[BLOCKED] $*" >&2; exit 2; }
need() { echo "[NEED] $*" >&2; exit 1; }
mode=${1:-Check}
[ "$#" -le 1 ] || stop "Usage: sh scripts/setup-e10.sh [Check|Install|Upgrade]"
case "$mode" in Check|Install|Upgrade) ;; *) stop "Expected Check, Install or Upgrade" ;; esac
[ "$(uname -s)" = Darwin ] || stop "macOS required. Windows: scripts\\setup-e10.cmd Check"
cpu=$(uname -m)
case "$cpu" in
  arm64) chip='Apple Silicon'; arch=arm64 ;;
  x86_64)
    if [ "$(sysctl -in sysctl.proc_translated 2>/dev/null || true)" = 1 ]; then
      chip='Apple Silicon (Rosetta 2)'; arch=arm64
    else
      chip=Intel; arch=x64
    fi ;;
  *) stop "Unrecognized CPU: $cpu" ;;
esac
echo "=== E10 local health report ==="
echo "[OK] macOS $chip"
guide="Install Node.js LTS ($arch) with npm from https://nodejs.org/ and reopen Terminal."
command -v node >/dev/null || need "$guide"
nodever=$(node -p 'process.versions.node') || need "$guide"
[ "${nodever%%.*}" -ge 18 ] || need "Node.js >= 18 required. $guide"
actual=$(node -p 'process.arch')
echo "[OK] Node.js $nodever ($actual)"
if [ "$actual" != "$arch" ]; then
  echo "[WARN] Native Node.js architecture is $arch. Check Rosetta and PATH."
fi
npmver=$(npm --version) || need "$guide"
root=$(npm root -g) || need "Check npm root -g"
prefix=$(npm prefix -g) || need "Check npm prefix -g"
case "$root" in /*) ;; *) stop "Invalid npm root" ;; esac
case "$prefix" in /*) ;; *) stop "Invalid npm prefix" ;; esac
echo "[OK] npm $npmver"
repo=$(CDPATH='' cd "$(dirname "$0")/.." && pwd)
codex=${CODEX_HOME:-"$HOME/.codex"}
skills="$codex/skills"
pkg=weaver-e10-builder
cli="$prefix/bin/e10-cli"
vendor="$skills/$pkg"
personal="$skills/zhuzhukun-e10"
bundle="$root/$pkg/skill-docs"
registry=https://registry.npmjs.org/
version() {
  sed -n 's/^version:[[:space:]]*\([0-9][0-9.]*\)[[:space:]]*$/\1/p' "$1/SKILL.md"
}
named() { [ -f "$1/SKILL.md" ] && grep -Eq "^name:[[:space:]]*$2[[:space:]]*$" "$1/SKILL.md"; }
main_ok() {
  named "$1" "$pkg" && [ -f "$1/_catalog.md" ] && [ -f "$1/references/common/guide-install.md" ]
}
flow_ok() {
  named "$1/actionflows" generating-actionflows && [ -f "$1/actionflows/references/designer-operations.md" ]
}
vendor_ok() { main_ok "$1" && flow_ok "$1" && [ "$(version "$1")" = "$2" ]; }
personal_ok() {
  named "$1" zhuzhukun-e10 && [ -f "$1/agents/openai.yaml" ] &&
    [ -f "$1/references/supplier.md" ] && [ -f "$1/references/assets-procurement.md" ]
}
manifest="$root/$pkg/package.json"
current=''
if [ -f "$manifest" ]; then
  current=$(node -p 'require(process.argv[1]).version' "$manifest") || stop "Unreadable CLI manifest"
  echo "$current" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || stop "Unexpected CLI version"
fi
active=$(command -v e10-cli || true)
if [ -n "$active" ] && [ "$active" != "$cli" ] && ! [ "$active" -ef "$cli" ]; then
  stop "Another e10-cli is first on PATH. Compare command -v e10-cli and npm prefix -g."
fi
runtime_ok() { [ -n "$1" ] && [ -x "$cli" ] && [ "$("$cli" --version)" = "$1" ]; }
row() {
  label=$1; shift
  if "$@"; then echo "[OK] $label"; else echo "[NEED] $label"; missing=1; fi
}
if [ "$mode" = Check ]; then
  missing=0
  row "E10 CLI ${current:-missing}" runtime_ok "$current"
  row "$pkg" main_ok "$vendor"
  row generating-actionflows flow_ok "$vendor"
  row zhuzhukun-e10 personal_ok "$personal"
  row "Version match" vendor_ok "$vendor" "$current"
  echo "[MANUAL] Verify login separately with e10-cli auth status."
  [ "$missing" = 0 ] || need "Review missing components. For first setup: sh scripts/setup-e10.sh Install"
  echo "[READY] Local tools passed. Login is separate."
  exit 0
fi
# npm may normalize doubled slashes or resolve an alias in the prefix.
bin_on_path() (
  IFS=:
  set -f
  for dir in $PATH; do
    if [ "$dir" = "$prefix/bin" ] || [ "$dir" -ef "$prefix/bin" ]; then exit 0; fi
  done
  exit 1
)
bin_on_path || need 'Add $(npm prefix -g)/bin to PATH first. See docs/e10-setup.md.'
target=${current:-1.8.27}
if [ "$mode" = Upgrade ]; then
  target=$(npm view "$pkg@latest" version --registry="$registry" --fetch-retries=1) || stop "Cannot query npm"
  echo "$target" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || stop "Unexpected npm version"
  node -e 'const [a,b]=process.argv.slice(1).map(s=>s.split(".").map(Number)); for(let i=0;i<3;i++) if(a[i]!==b[i])process.exit(a[i]>b[i]?1:0)' "${current:-0.0.0}" "$target" || stop "Refusing downgrade"
fi
for dest in "$vendor" "$personal"; do
  [ ! -L "$dest" ] || stop "Review linked skill directory first."
done
if [ -e "$personal" ]; then personal_ok "$personal" || stop "Review incomplete personal skill first."; fi
if [ -e "$vendor" ] && ! vendor_ok "$vendor" "$target"; then
  [ "$mode" = Upgrade ] || stop "Review installed vendor skill before Upgrade."
fi
if [ "$current" != "$target" ] || [ ! -x "$cli" ]; then
  npm install -g "$pkg@$target" --registry="$registry" --ignore-scripts --no-audit --no-fund --fetch-retries=1 ||
    stop "Check network and npm prefix permissions. See docs/e10-setup.md."
fi
runtime_ok "$target" || stop "CLI version check failed"
vendor_ok "$bundle" "$target" || stop "Invalid bundled skill"
mkdir -p "$skills"
stage=$(mktemp -d "$skills/.e10-stage.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
copy_tree() {
  [ -d "$1" ] && [ ! -L "$1" ] || stop "Invalid source"
  links=$(find "$1" -type l -print) || stop "Cannot inspect skill files"
  [ -z "$links" ] || stop "Unexpected link in skill files"
  cp -R "$1" "$2"
  find "$2" -type f -name '*.lnk' -delete
}
if ! vendor_ok "$vendor" "$target"; then
  copy_tree "$bundle" "$stage/vendor"
  vendor_ok "$stage/vendor" "$target" || stop "Incomplete staged skill"
  backup=''
  if [ -e "$vendor" ]; then
    mkdir -p "$codex/e10-backups"
    backup=$(mktemp -d "$codex/e10-backups/vendor.XXXXXXXX")/previous
    mv "$vendor" "$backup"
    echo "Previous vendor skill backed up to $backup"
  fi
  if ! mv "$stage/vendor" "$vendor"; then
    if [ -n "$backup" ]; then mv "$backup" "$vendor"; fi
    stop "Skill installation failed"
  fi
fi
if [ ! -e "$personal" ]; then
  copy_tree "$repo/skills/zhuzhukun-e10" "$stage/personal"
  personal_ok "$stage/personal" || stop "Incomplete personal skill"
  mv "$stage/personal" "$personal"
else
  echo "Kept existing personal skill."
fi
echo "Restart Codex after installation."
sh "$0" Check
