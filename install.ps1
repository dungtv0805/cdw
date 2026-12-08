# cdw installer for Windows (Windows PowerShell 5.1 or PowerShell 7): host mode for Kiro IDE, Claude Code or Codex.
#
# Run it in your project folder:
#   $env:CDW_HOST = 'kiro'; irm https://raw.githubusercontent.com/dungtv0805/cdw/main/install.ps1 | iex
# or, with a parameter instead of the variable:
#   & ([scriptblock]::Create((irm https://raw.githubusercontent.com/dungtv0805/cdw/main/install.ps1))) -HostName kiro
#
# It installs cdw into %USERPROFILE%\.cdw\app (no npm install: the programs are bundled), puts dw.cmd into
# %USERPROFILE%\.cdw\bin (added to your user PATH), and with a host wires the current folder (dw host): Kiro IDE,
# Claude Code or Codex then runs a dw team on its own subagents. On Windows cdw runs in host mode: the tmux mode (/dw)
# needs macOS, Linux or WSL.
#
# Environment:
#   CDW_HOST       kiro, claude or codex    (default none: the dw CLI only; -HostName wins)
#   CDW_REPO       GitHub repository        (default dungtv0805/cdw)
#   CDW_REF        branch or tag to install (default main)
#   CDW_ARCHIVE    tar.gz URL or local file (default the GitHub archive of CDW_REPO at CDW_REF)
#   CDW_HOME       install folder           (default %USERPROFILE%\.cdw)
#   CDW_UNINSTALL  1 removes cdw            (the files dw host wrote into projects stay; -Uninstall does the same)
param(
  [string]$HostName = $env:CDW_HOST,
  [switch]$Uninstall
)

function Install-Cdw {
  param([string]$HostName, [switch]$Uninstall)

  # A failure throws: exit would close the window that ran irm | iex
  $ErrorActionPreference = 'Stop'
  $ProgressPreference = 'SilentlyContinue'
  function Say([string]$Text) { Write-Host "==> $Text" -ForegroundColor Cyan }
  function Fail([string]$Text) { throw "cdw install: $Text" }

  $repo = if ($env:CDW_REPO) { $env:CDW_REPO } else { 'dungtv0805/cdw' }
  $ref = if ($env:CDW_REF) { $env:CDW_REF } else { 'main' }
  $archive = if ($env:CDW_ARCHIVE) { $env:CDW_ARCHIVE } else { "https://codeload.github.com/$repo/tar.gz/$ref" }
  $cdwHome = if ($env:CDW_HOME) { $env:CDW_HOME } else { Join-Path $env:USERPROFILE '.cdw' }
  $app = Join-Path $cdwHome 'app'
  $binDir = Join-Path $cdwHome 'bin'
  $installUrl = "https://raw.githubusercontent.com/$repo/$ref/install.ps1"
  $guideUrl = "https://github.com/$repo/blob/$ref/INSTALL.md#windows"
  $minNodeMajor = 20
  $hosts = @('kiro', 'claude', 'codex')

  if ($Uninstall -or $env:CDW_UNINSTALL -eq '1') {
    Say "Removing cdw from $app"
    foreach ($path in @($app, (Join-Path $binDir 'dw.cmd'))) {
      if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Recurse -Force }
    }
    $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    if ($userPath) {
      $kept = ($userPath -split ';' | Where-Object { $_ -and ($_.TrimEnd('\') -ine $binDir.TrimEnd('\')) }) -join ';'
      if ($kept -ne $userPath) { [Environment]::SetEnvironmentVariable('Path', $kept, 'User') }
    }
    # The variable would uninstall again at the next install from this window
    Remove-Item Env:\CDW_UNINSTALL -ErrorAction SilentlyContinue
    Say 'Done. Project files (.dw\ and the files dw host wrote: .kiro\, .mcp.json, .codex\, AGENTS.md) were left as they are.'
    return
  }

  $agentHost = if ($HostName) { $HostName.Trim().ToLowerInvariant() } else { '' }
  if ($agentHost -and ($hosts -notcontains $agentHost)) { Fail "unknown host '$agentHost': use kiro, claude or codex" }
  $project = (Get-Location).ProviderPath
  if ($agentHost -and ($project.TrimEnd('\') -ieq $env:USERPROFILE.TrimEnd('\'))) {
    Fail 'a host wires the current folder: run the installer in your project folder, not in your home folder'
  }

  $nodeCommand = Get-Command node -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
  if (-not $nodeCommand) { Fail "Node.js $minNodeMajor or newer is required: install it from https://nodejs.org and open a new window" }
  $node = $nodeCommand.Path
  $nodeMajor = [int](& $node -p "process.versions.node.split('.')[0]")
  if ($nodeMajor -lt $minNodeMajor) { Fail "Node.js $minNodeMajor or newer is required (found $(& $node --version))" }
  # Windows' own bsdtar: a GNU tar earlier on PATH (Git) reads C:\... as a remote host
  $tar = Join-Path $env:SystemRoot 'System32\tar.exe'
  if (-not (Test-Path -LiteralPath $tar)) { Fail 'tar.exe is missing (it ships with Windows 10 1803 and newer)' }

  New-Item -ItemType Directory -Force -Path $cdwHome | Out-Null
  # Extracted next to the install folder: a move between two drives fails
  $work = Join-Path $cdwHome ('install-' + [guid]::NewGuid().ToString('N'))
  New-Item -ItemType Directory -Path $work | Out-Null
  try {
    $tgz = Join-Path $work 'cdw.tar.gz'
    Say "Downloading $archive"
    if ($archive -match '^https?://') {
      [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
      Invoke-WebRequest -UseBasicParsing -Uri $archive -OutFile $tgz
    } else {
      if (-not (Test-Path -LiteralPath $archive)) { Fail "archive not found: $archive" }
      Copy-Item -LiteralPath $archive -Destination $tgz
    }
    $src = Join-Path $work 'src'
    New-Item -ItemType Directory -Path $src | Out-Null
    & $tar -xzf $tgz -C $src
    if ($LASTEXITCODE -ne 0) { Fail "could not extract $archive" }
    $manifest = Get-ChildItem -LiteralPath $src -Filter 'package.json' -Recurse -Depth 1 | Select-Object -First 1
    if (-not $manifest) { Fail 'the archive has no package.json' }
    $pkg = $manifest.DirectoryName
    foreach ($part in @('dist\dw\main.js', 'dist\dw\mcp.js')) {
      if (-not (Test-Path -LiteralPath (Join-Path $pkg $part))) { Fail "the archive is not a built cdw package with host mode (no $part): install cdw 0.2.1 or newer" }
    }
    $version = & $node -p 'require(process.argv[1]).version' (Join-Path $pkg 'package.json')

    Say "Installing cdw $version into $app"
    $next = "$app.new"
    $old = "$app.old"
    foreach ($dir in @($next, $old)) {
      if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
    }
    Move-Item -LiteralPath $pkg -Destination $next
    try {
      if (Test-Path -LiteralPath $app) { Move-Item -LiteralPath $app -Destination $old }
    } catch {
      Fail "could not replace $app (a program may still run from it: close Kiro, Claude Code or Codex and run the installer again): $($_.Exception.Message)"
    }
    Move-Item -LiteralPath $next -Destination $app
    if (Test-Path -LiteralPath $old) { Remove-Item -LiteralPath $old -Recurse -Force -ErrorAction SilentlyContinue }
  } finally {
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
  }

  $main = Join-Path $app 'dist\dw\main.js'
  & $node $main --help | Out-Null
  if ($LASTEXITCODE -ne 0) { Fail "the installed dw does not start: $node $main --help" }

  New-Item -ItemType Directory -Force -Path $binDir | Out-Null
  $shim = Join-Path $binDir 'dw.cmd'
  Set-Content -LiteralPath $shim -Encoding Ascii -Value "@echo off`r`nnode `"%~dp0..\app\dist\dw\main.js`" %*"
  $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
  $userEntries = @()
  if ($userPath) { $userEntries = @($userPath -split ';' | Where-Object { $_ }) }
  if (-not ($userEntries | Where-Object { $_.TrimEnd('\') -ieq $binDir.TrimEnd('\') })) {
    [Environment]::SetEnvironmentVariable('Path', (($userEntries + $binDir) -join ';'), 'User')
    Say "Added $binDir to your user PATH (new windows find dw)"
  }
  if (-not (($env:Path -split ';') | Where-Object { $_.TrimEnd('\') -ieq $binDir.TrimEnd('\') })) { $env:Path = "$env:Path;$binDir" }

  $hostOut = @()
  if ($agentHost) {
    Say "Wiring $project for $agentHost (host mode: the team runs as its own subagents)"
    $hostOut = @(& $node $main --project $project host $agentHost)
    if ($LASTEXITCODE -ne 0) { Fail "dw host $agentHost failed in $project" }
  }

  Write-Host ''
  if ($agentHost) {
    Write-Host "cdw $version is installed, and $project runs teams on $agentHost's own subagents."
    $hostOut | ForEach-Object { Write-Host $_ }
    Write-Host ''
    Write-Host "The files hold this machine's paths: keep them out of git (each teammate runs the installer)."
  } else {
    Write-Host "cdw $version is installed. Wire a project for an agent host: in the project folder run  dw host kiro  (or claude, codex)."
  }
  Write-Host "Guide: $guideUrl"
  Write-Host "Update: run the install command again.   Uninstall: `$env:CDW_UNINSTALL = '1'; irm $installUrl | iex"
}

Install-Cdw -HostName $HostName -Uninstall:$Uninstall
