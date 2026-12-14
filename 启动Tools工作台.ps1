$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$node = 'D:\Program Files\nodejs\node.exe'
$vitePackage = Get-ChildItem -LiteralPath (Join-Path $root 'node_modules\.pnpm') -Directory -Filter 'vite@*' -ErrorAction SilentlyContinue | Select-Object -First 1
$vite = if ($vitePackage) { Join-Path $vitePackage.FullName 'node_modules\vite\bin\vite.js' } else { '' }
$log = Join-Path $root 'workbench-start.log'

if (-not (Test-Path -LiteralPath $node)) { throw "找不到 Node.js：$node" }
if (-not $vite -or -not (Test-Path -LiteralPath $vite)) { throw '找不到 Vite。请先运行 pnpm install。' }

$listener = Get-NetTCPConnection -LocalPort 5174 -State Listen -ErrorAction SilentlyContinue
if (-not $listener) {
  Start-Process -FilePath $node -ArgumentList @((Join-Path $root 'server.js')) -WorkingDirectory $root -WindowStyle Hidden -RedirectStandardOutput $log -RedirectStandardError $log
}

$frontend = Start-Process -FilePath $node -ArgumentList @($vite, '--host', '127.0.0.1') -WorkingDirectory $root -WindowStyle Hidden -PassThru
try {
  $ready = $false
  for ($i = 0; $i -lt 30; $i++) {
    try {
      $response = Invoke-WebRequest -UseBasicParsing -Uri 'http://127.0.0.1:8001' -TimeoutSec 1
      if ($response.StatusCode -eq 200) { $ready = $true; break }
    } catch {}
    Start-Sleep -Seconds 1
  }
  if (-not $ready) { throw '前端未能在 30 秒内启动，请查看 workbench-start.log。' }
  Start-Process 'http://127.0.0.1:8001'
} catch {
  if ($frontend -and -not $frontend.HasExited) { Stop-Process -Id $frontend.Id -Force -ErrorAction SilentlyContinue }
  throw
}
