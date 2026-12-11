# CS2 Edge Dash helper. Listens on this PC only. Counter-Strike 2 sends it the match data,
# and the widget on your Xeneon Edge asks it for the latest copy. Nothing leaves this PC.
$port = 3210
$script:body = $null
$script:at = 0

function Now-Ms { [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds() }

# Try to put the game config where Counter-Strike 2 reads it. Never stops the helper if it can't.
function Install-GameConfig {
  try {
    $source = Join-Path $PSScriptRoot 'gamestate_integration_cs2edge.cfg'
    if (-not (Test-Path $source)) { return }
    $libs = @()
    $steam = $null
    try { $steam = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction Stop).SteamPath } catch {}
    if ($steam) {
      $steam = $steam.Replace('/', '\')
      $libs += $steam
      $vdf = Join-Path $steam 'steamapps\libraryfolders.vdf'
      if (Test-Path $vdf) {
        foreach ($m in [regex]::Matches((Get-Content $vdf -Raw), '"path"\s+"([^"]+)"')) {
          $libs += $m.Groups[1].Value.Replace('\\', '\')
        }
      }
    }
    foreach ($lib in ($libs | Select-Object -Unique)) {
      $cfg = Join-Path $lib 'steamapps\common\Counter-Strike Global Offensive\game\csgo\cfg'
      if (Test-Path $cfg) {
        $target = Join-Path $cfg 'gamestate_integration_cs2edge.cfg'
        $same = (Test-Path $target) -and ((Get-FileHash $source).Hash -eq (Get-FileHash $target).Hash)
        if (-not $same) {
          Copy-Item $source $target -Force
          Write-Host "Game config installed. If Counter-Strike 2 is already running, restart it once."
        }
        return
      }
    }
    Write-Host "Could not find Counter-Strike 2 to install the game config. See the install notes."
  } catch {
    Write-Host "Could not install the game config: $($_.Exception.Message)"
  }
}

function Send-Reply($stream, $status, $type, $text) {
  $payload = [System.Text.Encoding]::UTF8.GetBytes($text)
  $head = "HTTP/1.1 $status`r`nAccess-Control-Allow-Origin: *`r`nAccess-Control-Allow-Methods: GET, OPTIONS`r`nAccess-Control-Allow-Headers: *`r`nCache-Control: no-store`r`nContent-Type: $type`r`nContent-Length: $($payload.Length)`r`nConnection: close`r`n`r`n"
  $bytes = [System.Text.Encoding]::ASCII.GetBytes($head)
  $stream.Write($bytes, 0, $bytes.Length)
  if ($payload.Length -gt 0) { $stream.Write($payload, 0, $payload.Length) }
}

Install-GameConfig

$listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, $port)
try { $listener.Start() } catch { Write-Host "Could not start: $($_.Exception.Message)"; Write-Host "Is the helper already running in another window?"; Read-Host "Press Enter to close"; return }
Write-Host "CS2 Edge helper running. Leave this window open while you play."
$count = 0
while ($true) {
  if (-not $listener.Pending()) { Start-Sleep -Milliseconds 10; continue }
  $client = $listener.AcceptTcpClient()
  try {
    $stream = $client.GetStream()
    $stream.ReadTimeout = 3000
    $head = New-Object System.Text.StringBuilder
    while (-not $head.ToString().EndsWith("`r`n`r`n")) {
      $b = $stream.ReadByte()
      if ($b -lt 0) { break }
      [void]$head.Append([char]$b)
    }
    $headers = $head.ToString()
    $first = ($headers -split "`r`n")[0]
    if ($first -like 'POST *') {
      $length = 0
      if ($headers -match '(?im)^Content-Length:\s*(\d+)') { $length = [int]$Matches[1] }
      if ($headers -match '(?im)^Expect:\s*100-continue') {
        $go = [System.Text.Encoding]::ASCII.GetBytes("HTTP/1.1 100 Continue`r`n`r`n")
        $stream.Write($go, 0, $go.Length)
      }
      $buf = New-Object byte[] $length
      $read = 0
      while ($read -lt $length) {
        $n = $stream.Read($buf, $read, $length - $read)
        if ($n -le 0) { break }
        $read += $n
      }
      $ok = [System.Text.Encoding]::ASCII.GetBytes("HTTP/1.1 200 OK`r`nContent-Length: 0`r`nConnection: close`r`n`r`n")
      $stream.Write($ok, 0, $ok.Length)
      if ($read -gt 0) {
        $script:body = [System.Text.Encoding]::UTF8.GetString($buf, 0, $read)
        $script:at = Now-Ms
        $count++
        if ($count -eq 1) { Write-Host "$((Get-Date).ToString('HH:mm:ss'))  Counter-Strike 2 is sending data." }
      }
    } elseif ($first -like 'GET /state*') {
      $payload = if ($script:body) { $script:body } else { 'null' }
      Send-Reply $stream '200 OK' 'application/json' ('{"receivedAt":' + $script:at + ',"now":' + (Now-Ms) + ',"payload":' + $payload + '}')
    } elseif ($first -like 'OPTIONS *') {
      Send-Reply $stream '204 No Content' 'text/plain' ''
    } else {
      Send-Reply $stream '404 Not Found' 'text/plain' 'not found'
    }
  } catch {
    Write-Host "Skipped one request: $($_.Exception.Message)"
  } finally {
    $client.Close()
  }
}
