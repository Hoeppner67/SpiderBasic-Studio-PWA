param(
    [Parameter(Mandatory=$true)]
    [string]$PreviewExe
)

$ErrorActionPreference = 'Stop'
$exe = (Get-Item -LiteralPath $PreviewExe).FullName
if (-not [IO.Path]::IsPathRooted($exe) -or [IO.Path]::GetExtension($exe) -ne '.exe') {
    throw 'Provide a compiled WebServerPreview.exe.'
}

# Only synthetic data in a newly created test area. No original installation.
$work = Join-Path ([IO.Path]::GetTempPath()) ('SB Studio HTTP ' + [Guid]::NewGuid().ToString('N'))
$root = Join-Path $work 'Web App'
$outside = Join-Path $work 'Outside'
$installation = Join-Path $work 'SB Test'
$runtime = Join-Path $installation 'Libraries\JavaScript'
$runtimeJunction = Join-Path $runtime 'escape'
$junction = Join-Path $root 'escape'
$hardlink = Join-Path $root 'linked.txt'
$server = $null
$second = $null
$junctionMade = $false
$runtimeJunctionMade = $false
$encoding = [Text.Encoding]::GetEncoding(28591)
$crlf = "`r`n"
$checks = 0

function Start-Preview([int]$requestedPort, [string]$runtimePath = '') {
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = $exe
    $psi.Arguments = '"' + $root + '" ' + $requestedPort
    if ($runtimePath) { $psi.Arguments += ' "' + $runtimePath + '"' }
    $psi.WorkingDirectory = $work
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.CreateNoWindow = $true
    $p = [Diagnostics.Process]::Start($psi)
    return $p
}

function Stop-Preview($process) {
    if ($null -ne $process) {
        try {
            if (-not $process.HasExited) { $process.Kill(); $process.WaitForExit() }
        } finally { $process.Dispose() }
    }
}

function Assert-True([bool]$condition, [string]$message) {
    if (-not $condition) { throw "FAIL: $message" }
    $script:checks++
    Write-Host "PASS: $message"
}

function Request-Raw([string]$target, [string]$method = 'GET', [string]$hostValue = '', [switch]$fragment) {
    if (-not $hostValue) { $hostValue = "127.0.0.1:$port" }
    $tcp = [Net.Sockets.TcpClient]::new()
    $output = [IO.MemoryStream]::new()
    try {
        $tcp.Connect('127.0.0.1', $port)
        $stream = $tcp.GetStream()
        $stream.ReadTimeout = 15000
        $stream.WriteTimeout = 5000
        $request = "$method $target HTTP/1.1${crlf}Host: $hostValue${crlf}Connection: close${crlf}${crlf}"
        $bytes = [Text.Encoding]::ASCII.GetBytes($request)
        if ($fragment) {
            $stream.Write($bytes, 0, 3)
            Start-Sleep -Milliseconds 100
            $stream.Write($bytes, 3, $bytes.Length - 3)
        } else {
            $stream.Write($bytes, 0, $bytes.Length)
        }
        $buffer = New-Object byte[] 16384
        while (($read = $stream.Read($buffer, 0, $buffer.Length)) -gt 0) {
            $output.Write($buffer, 0, $read)
            if ($output.Length -gt 1048576) { throw 'Unexpectedly large smoke-test response.' }
        }
        $raw = $encoding.GetString($output.ToArray())
        $split = $raw.IndexOf($crlf + $crlf)
        if ($split -lt 0) { throw 'Missing HTTP response header.' }
        $header = $raw.Substring(0, $split)
        if ($header -notmatch '^HTTP/1\.1 ([0-9]{3}) ') { throw "Invalid HTTP status: $header" }
        $status = [int]$Matches[1]
        return [pscustomobject]@{
            Status = $status
            Header = $header
            Body = $encoding.GetBytes($raw.Substring($split + 4))
        }
    } finally {
        $output.Dispose()
        $tcp.Dispose()
    }
}

try {
    New-Item -ItemType Directory -Path $work | Out-Null
    New-Item -ItemType Directory -Path $root, $outside, (Join-Path $runtime 'dojo'), (Join-Path $root 'spiderbasic\libraries\javascript'), (Join-Path $root 'spiderbasic\compilers') -Force | Out-Null
    foreach ($marker in @('platform.js','init.js','main.js','dojo\dojo.js')) {
        [IO.File]::WriteAllText((Join-Path $runtime $marker), 'RUNTIME ' + $marker, [Text.Encoding]::ASCII)
    }
    # Decoys prove that the reserved namespace never falls back to the app root.
    [IO.File]::WriteAllText((Join-Path $root 'spiderbasic\libraries\javascript\platform.js'), 'APP SHADOW', [Text.Encoding]::ASCII)
    [IO.File]::WriteAllText((Join-Path $root 'spiderbasic\libraries\javascript\missing.js'), 'APP SHADOW', [Text.Encoding]::ASCII)
    [IO.File]::WriteAllText((Join-Path $root 'spiderbasic\compilers\secret.js'), 'APP SHADOW', [Text.Encoding]::ASCII)
    [IO.File]::WriteAllText((Join-Path $installation 'secret.txt'), 'INSTALLATION SECRET', [Text.Encoding]::ASCII)
    [IO.File]::WriteAllText((Join-Path $root 'index.html'), '<!doctype html><title>Studio</title><p>HTTP preview OK</p>', [Text.Encoding]::ASCII)
    [IO.File]::WriteAllText((Join-Path $root 'app.js'), 'console.log("Studio");', [Text.Encoding]::ASCII)
    [IO.File]::WriteAllBytes((Join-Path $root 'empty module.wasm'), [byte[]](0,97,115,109,1,0,0,0))
    [IO.File]::WriteAllText((Join-Path $outside 'secret.txt'), 'OUTSIDE', [Text.Encoding]::ASCII)
    [IO.File]::WriteAllText((Join-Path $root 'private.pb'), 'NOT AN ASSET', [Text.Encoding]::ASCII)
    $payload = New-Object byte[] 40000
    for ($i=0; $i -lt $payload.Length; $i++) { $payload[$i] = $i % 251 }
    [IO.File]::WriteAllBytes((Join-Path $root 'payload.bin'), $payload)
    # NTFS test only: the final handle must not escape through a junction or hardlink.
    New-Item -ItemType Junction -Path $junction -Target $outside | Out-Null
    $junctionMade = $true
    New-Item -ItemType HardLink -Path $hardlink -Target (Join-Path $outside 'secret.txt') | Out-Null

    New-Item -ItemType Junction -Path $runtimeJunction -Target $outside | Out-Null
    $runtimeJunctionMade = $true

    $server = Start-Preview 0 $runtime
    $ready = $server.StandardOutput.ReadLineAsync()
    if (-not $ready.Wait(10000)) { throw 'No READY line in 10 seconds.' }
    if ($ready.Result -notmatch '^READY http://127\.0\.0\.1:(\d+)/$') { throw "Unexpected server start: $($ready.Result)" }
    $port = [int]$Matches[1]
    Assert-True ($port -ge 19080 -and $port -le 19111) 'Automatic port in allowed range'
    $listeners = @(Get-NetTCPConnection -OwningProcess $server.Id -State Listen)
    Assert-True ($listeners.Count -eq 1 -and $listeners[0].LocalAddress -eq '127.0.0.1' -and $listeners[0].LocalPort -eq $port) 'Loopback binding only'

    $r = Request-Raw '/' -fragment
    Assert-True ($r.Status -eq 200 -and $encoding.GetString($r.Body) -match 'HTTP preview OK') 'Fragmented GET /'
    $r = Request-Raw '/app.js?t=42'
    Assert-True ($r.Status -eq 200 -and $r.Header -match 'text/javascript' -and $r.Header -match 'Cache-Control: no-store') 'JavaScript, query and cache headers'
    $r = Request-Raw '/empty%20module.wasm'
    Assert-True ($r.Status -eq 200 -and $r.Header -match 'application/wasm' -and [Convert]::ToBase64String($r.Body) -eq 'AGFzbQEAAAA=') 'WASM and percent-encoded space'
    $r = Request-Raw '/payload.bin'
    Assert-True ($r.Status -eq 200 -and [Convert]::ToBase64String($r.Body) -eq [Convert]::ToBase64String($payload)) 'Binary file spanning multiple chunks'
    $r = Request-Raw '/payload.bin' -method HEAD
    Assert-True ($r.Status -eq 200 -and $r.Body.Length -eq 0 -and $r.Header -match 'Content-Length: 40000') 'HEAD has correct length and no body'
    Assert-True ((Request-Raw '/missing.html').Status -eq 404) 'Missing asset'
    Assert-True ((Request-Raw '/' -method POST).Status -eq 405) 'Read-only methods'
    Assert-True ((Request-Raw '/' -hostValue "example.invalid:$port").Status -eq 400) 'Unexpected Host rejected'
    foreach ($target in @('/../Outside/secret.txt','/%2e%2e/Outside/secret.txt','/%252e%252e/Outside/secret.txt','/..%5cOutside/secret.txt','/index.html%00.txt','/index.html:secret','/NUL.txt','/private.pb','/escape/secret.txt','/linked.txt')) {
        $r = Request-Raw $target
        Assert-True ($r.Status -in @(403,404) -and $r.Body.Length -eq 0) "Reject $target"
    }

    $r = Request-Raw '/spiderbasic/libraries/javascript/platform.js?t=42'
    Assert-True ($r.Status -eq 200 -and $encoding.GetString($r.Body) -ceq 'RUNTIME platform.js' -and $r.Header -match 'text/javascript') 'Runtime alias, query and correct source root'
    $r = Request-Raw '/spiderbasic/libraries/javascript/dojo/dojo.js'
    Assert-True ($r.Status -eq 200 -and $encoding.GetString($r.Body) -ceq 'RUNTIME dojo\dojo.js') 'Nested runtime asset'
    foreach ($target in @('/spiderbasic/libraries/javascript/missing.js','/spiderbasic/compilers/secret.js','/spiderbasic/secret.txt','/spiderbasic/libraries/javascript/%2e%2e/%2e%2e/secret.txt','/spiderbasic/libraries/javascript/escape/secret.txt')) {
        $r = Request-Raw $target
        Assert-True ($r.Status -in @(403,404) -and $r.Body.Length -eq 0) "Runtime isolation: $target"
    }

    $second = Start-Preview $port
    if (-not $second.WaitForExit(5000)) { throw 'Second server did not reject occupied port.' }
    Assert-True ($second.ExitCode -ne 0) 'Explicit occupied port rejected'
    Assert-True ((Request-Raw '/').Status -eq 200) 'Original preview still responds'
    Write-Host "$checks checks passed on this Windows run."
} finally {
    Stop-Preview $second
    Stop-Preview $server
    # Delete the junction itself first; never recursively traverse it.
    if ($junctionMade) { [IO.Directory]::Delete($junction) }
    if ($runtimeJunctionMade) { [IO.Directory]::Delete($runtimeJunction) }
    if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force }
}
