# export_vox.ps1 — batch convert .vox -> .glb (and optionally PNG sprites)
#
# Status: Phase 1 stub. Lists discovered .vox files under assets/vox/ and the
# would-be output paths under assets/models/. Phase 2 wires in the actual
# Blockbench / Avoyd CLI conversion.
#
# Usage (from repo root):
#   pwsh ./tools/export_vox.ps1

$ErrorActionPreference = 'Stop'

$repoRoot   = Resolve-Path (Join-Path $PSScriptRoot '..')
$voxRoot    = Join-Path $repoRoot 'assets/vox'
$modelsRoot = Join-Path $repoRoot 'assets/models'

if (-not (Test-Path $voxRoot)) {
    Write-Error "No vox source directory at $voxRoot"
    exit 1
}

$voxFiles = Get-ChildItem -Path $voxRoot -Recurse -Filter *.vox -File

if ($voxFiles.Count -eq 0) {
    Write-Host "No .vox files found under $voxRoot. Drop authored files in to test the pipeline."
    exit 0
}

Write-Host "Found $($voxFiles.Count) .vox file(s):"
foreach ($f in $voxFiles) {
    $rel    = $f.FullName.Substring($voxRoot.Length).TrimStart('\','/')
    $glbOut = Join-Path $modelsRoot ([IO.Path]::ChangeExtension($rel, '.glb'))
    $glbRel = $glbOut.Substring($repoRoot.Path.Length).TrimStart('\','/')
    Write-Host ("  {0}  ->  {1}" -f $rel, $glbRel)
}

Write-Host ""
Write-Host '(Phase 1 stub: no conversion performed. Phase 2 will wire in the .vox to .glb toolchain.)'
