# Windows PowerShell 5.1+ / PowerShell 7. No sign-in, no E10 data access.
[CmdletBinding()]
param(
  [ValidateSet('Check','Install','Upgrade')][string]$Mode = 'Check',
  [ValidatePattern('^\d+\.\d+\.\d+$')][string]$Version,
  [switch]$CheckLatest
)
$ErrorActionPreference = 'Stop'
$package = 'weaver-e10-builder'
$registry = 'https://registry.npmjs.org/'
$baseline = '1.8.27'
$repo = Split-Path $PSScriptRoot -Parent
$codex = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }
$skills = Join-Path $codex 'skills'
$vendor = Join-Path $skills $package
$personal = Join-Path $skills 'zhuzhukun-e10'
function Read-SkillVersion([string]$folder) {
  $file = Join-Path $folder 'SKILL.md'
  if (Test-Path -LiteralPath $file -PathType Leaf) {
    $body = Get-Content -LiteralPath $file -Encoding UTF8 -Raw
    if ($body -match '(?m)^version:\s*(\d+\.\d+\.\d+)\s*$') { return $Matches[1] }
  }
  return ''
}
function Test-SkillBundle([string]$folder) {
  foreach ($part in @('SKILL.md','_catalog.md','references/common/guide-install.md',
      'actionflows/SKILL.md','actionflows/references/designer-operations.md')) {
    if (!(Test-Path -LiteralPath (Join-Path $folder $part) -PathType Leaf)) { return $false }
  }
  return [bool]((Get-Content (Join-Path $folder 'actionflows/SKILL.md') -Raw -Encoding UTF8) -match '(?m)^name:\s*generating-actionflows\s*$')
}
function Invoke-CheckedNpm {
  $result = & npm.cmd @args
  if ($LASTEXITCODE -ne 0) { throw "npm failed. Check network, registry and npm prefix permissions." }
  return $result
}
function Copy-SkillTree([string]$source, [string]$target) {
  if (Test-Path -LiteralPath $target) { throw "Destination already exists: $target" }
  $base = (Resolve-Path -LiteralPath $source).Path
  $entries = @(Get-ChildItem -LiteralPath $base -Recurse -Force)
  if ($entries | Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint }) { throw 'Unexpected link in skill tree.' }
  foreach ($item in $entries) {
    if ($item.PSIsContainer -or $item.Extension -eq '.lnk') { continue }
    $dest = Join-Path $target $item.FullName.Substring($base.Length+1)
    [IO.Directory]::CreateDirectory((Split-Path $dest -Parent)) | Out-Null
    Copy-Item -LiteralPath $item.FullName -Destination $dest
  }
}
if (!(Get-Command node.exe -ErrorAction SilentlyContinue) -or !(Get-Command npm.cmd -ErrorAction SilentlyContinue)) {
  throw 'Install Node.js LTS with npm from https://nodejs.org/ and reopen PowerShell.'
}
$nodeVersion = & node.exe -p 'process.versions.node'
if ($LASTEXITCODE -ne 0 -or [version]$nodeVersion -lt [version]'18.0.0') { throw 'Node.js 18+ required. Use a supported LTS release.' }
$root = (Invoke-CheckedNpm root -g).Trim()
$manifest = Join-Path $root "$package/package.json"
$current = ''
if (Test-Path -LiteralPath $manifest) {
  $current = (Get-Content -LiteralPath $manifest -Raw -Encoding UTF8 | ConvertFrom-Json).version
}
$skillVersion = Read-SkillVersion $vendor
$complete = Test-SkillBundle $vendor
$localSkill = Test-Path -LiteralPath (Join-Path $personal 'SKILL.md')
$cliPath = Join-Path (Split-Path $root -Parent) 'e10-cli.cmd'
$active = Get-Command e10-cli.cmd -ErrorAction SilentlyContinue
$pathOK = $active -and [IO.Path]::GetFullPath($active.Source) -eq [IO.Path]::GetFullPath($cliPath)
Write-Output "Node $nodeVersion | npm global CLI: $current | official skill: $skillVersion | bundle complete: $complete | personal skill: $localSkill | CLI on PATH: $pathOK"
if ($CheckLatest -or ($Mode -eq 'Upgrade' -and !$Version)) {
  $latest = (Invoke-CheckedNpm view "$package@latest" version "--registry=$registry" --fetch-retries=1).Trim()
  if ($latest -notmatch '^\d+\.\d+\.\d+$') { throw 'Unexpected registry version.' }
  Write-Output "npm latest: $latest"
}
if ($Mode -eq 'Check') {
  if (!$current -or !$complete -or !$localSkill -or !$pathOK -or $skillVersion -ne $current -or ($Version -and $Version -ne $current)) {
    throw 'Setup incomplete or versions differ. See docs/e10-setup.md.'
  }
  Write-Output 'Local checks passed. Login was not checked.'
  return
}
if (!$Version) {
  $Version = if ($Mode -eq 'Upgrade') { $latest } elseif ($current) { $current } else { $baseline }
}
if ($current -and [version]$Version -lt [version]$current) { throw 'Refusing downgrade.' }
if ($current -and $current -ne $Version -and $Mode -ne 'Upgrade') { throw 'Changing the installed CLI requires -Mode Upgrade.' }
if ($active -and !$pathOK) { throw 'Another e10-cli.cmd is first on PATH. Resolve the conflict before installing.' }
if (!$localSkill -and (Test-Path -LiteralPath $personal)) { throw 'Existing personal skill directory is incomplete. Review it first.' }
$replace = !$complete -or $skillVersion -ne $Version
if ($replace -and (Test-Path -LiteralPath $vendor) -and $Mode -ne 'Upgrade') { throw 'Vendor skill exists and differs. Review before using -Mode Upgrade.' }
if ($current -ne $Version -or !(Test-Path -LiteralPath $cliPath)) {
  Write-Output "Installing $package@$Version from npm"
  Invoke-CheckedNpm install -g "$package@$Version" "--registry=$registry" --ignore-scripts --no-audit --no-fund --fetch-retries=1 | Out-Host
}
$bundle = Join-Path $root "$package/skill-docs"
if (!(Test-SkillBundle $bundle) -or (Read-SkillVersion $bundle) -ne $Version) { throw 'Bundled skill missing or incompatible. Keep existing skills and review the release.' }
[IO.Directory]::CreateDirectory($skills) | Out-Null
if ($replace) {
  $stage = Join-Path $codex ('e10-stage-' + [guid]::NewGuid().ToString('N'))
  Copy-SkillTree $bundle $stage
  if (!(Test-SkillBundle $stage)) { throw 'Staged skill is incomplete.' }
  $backup = $null
  if (Test-Path -LiteralPath $vendor) {
    $old = Get-Item -LiteralPath $vendor -Force
    if (!$old.PSIsContainer -or ($old.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw 'Review vendor skill path manually.' }
    $backup = Join-Path $codex ('e10-backups/weaver-e10-builder-' + [guid]::NewGuid().ToString('N'))
    [IO.Directory]::CreateDirectory((Split-Path $backup -Parent)) | Out-Null
    Move-Item -LiteralPath $vendor -Destination $backup
    Write-Output "Previous skill backed up to $backup"
  }
  try { Move-Item -LiteralPath $stage -Destination $vendor }
  catch {
    if ($backup -and !(Test-Path -LiteralPath $vendor)) { Move-Item -LiteralPath $backup -Destination $vendor }
    throw
  }
}
if (!$localSkill) { Copy-SkillTree (Join-Path $repo 'skills/zhuzhukun-e10') $personal }
else { Write-Output 'Kept existing personal skill.' }
$actual = & $cliPath --version
if ($LASTEXITCODE -ne 0 -or "$actual".Trim() -ne $Version) { throw 'CLI version verification failed.' }
Write-Output "CLI $actual verified. Restart Codex after installation. Verify login separately."
& $PSCommandPath -Mode Check -Version $Version
