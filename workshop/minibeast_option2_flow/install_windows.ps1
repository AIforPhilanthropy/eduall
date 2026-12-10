# EduAll minibeast · option 2 (flow only) · installer for AnythingLLM Desktop (Windows). Run install_windows.bat.
Set-Location -Path $PSScriptRoot
$here = ($PSScriptRoot -replace '\\','/')
$storage = if ($env:ANYTHINGLLM_STORAGE) { $env:ANYTHINGLLM_STORAGE } else { Join-Path $env:APPDATA "anythingllm-desktop\storage" }
if (-not (Test-Path $storage)) { Write-Host "AnythingLLM Desktop storage not found: $storage"; Read-Host "Press Enter"; exit 1 }
New-Item -ItemType Directory -Force -Path "runs" | Out-Null
$dest = Join-Path $storage "plugins\agent-skills"; New-Item -ItemType Directory -Force -Path $dest | Out-Null
Get-ChildItem -Directory -Path "agent-skills" | ForEach-Object {
  $t = Join-Path $dest $_.Name; if (Test-Path $t) { Remove-Item -Recurse -Force $t }
  Copy-Item -Recurse -Path $_.FullName -Destination $t
  $pj = Join-Path $t "plugin.json"
  if (Test-Path $pj) { $j = Get-Content -Raw $pj | ConvertFrom-Json; if ($j.setup_args.DATA_DIR) { $j.setup_args.DATA_DIR | Add-Member -NotePropertyName value -NotePropertyValue $here -Force; $j.setup_args.DATA_DIR.input.default = $here; $j | ConvertTo-Json -Depth 10 | Set-Content -Encoding UTF8 $pj } }
  Write-Host "  installed skill: $($_.Name)"
}
$api = "http://localhost:3001/api"
try { Invoke-RestMethod -Uri "$api/ping" | Out-Null } catch { Write-Host "AnythingLLM is not running: open it and run the installer again."; Read-Host "Press Enter"; exit 1 }
Get-ChildItem "flows\*.json" | ForEach-Object {
  $cfg = (Get-Content -Raw -Encoding UTF8 $_.FullName).Replace("__DATA_DIR__", $here) | ConvertFrom-Json
  $body = @{ name = $cfg.name; uuid = $cfg.uuid; config = $cfg } | ConvertTo-Json -Depth 20
  try { Invoke-RestMethod -Method Post -Uri "$api/agent-flows/save" -ContentType "application/json; charset=utf-8" -Body ([Text.Encoding]::UTF8.GetBytes($body)) | Out-Null; Write-Host "  saved agent flow: $($cfg.name)" } catch { Write-Host "  could not save $($cfg.name) (build it by hand: README.md)" }
}
$ws = Invoke-RestMethod -Uri "$api/workspaces"
$slug = ($ws.workspaces | Where-Object { $_.slug -eq "minibeast-flow" } | Select-Object -First 1).slug
if (-not $slug) { $slug = (Invoke-RestMethod -Method Post -Uri "$api/workspace/new" -ContentType "application/json" -Body '{"name":"minibeast-flow"}').workspace.slug }
$s = Get-Content -Raw -Encoding UTF8 "workspace_settings.json"
Invoke-RestMethod -Method Post -Uri "$api/workspace/$slug/update" -ContentType "application/json; charset=utf-8" -Body ([Text.Encoding]::UTF8.GetBytes($s)) | Out-Null
Write-Host "Workspace '$slug' configured. Open it in AnythingLLM and follow README.md."
Read-Host "Press Enter to close"
