$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$tool = 'fiber'
$repository = if ($env:FIBER_REPOSITORY) { $env:FIBER_REPOSITORY } else { 'd-fiber/fiber' }
$downloadBase = if ($env:FIBER_DOWNLOAD_BASE) { $env:FIBER_DOWNLOAD_BASE } else { "https://github.com/$repository/releases/download" }
$apiBase = if ($env:FIBER_API_BASE) { $env:FIBER_API_BASE } else { 'https://api.github.com' }
$version = $env:FIBER_VERSION
$root = if ($env:FIBER_HOME) { $env:FIBER_HOME } else { Join-Path $env:LOCALAPPDATA $tool }

function Fail([string] $message) {
  throw "$tool install: $message"
}

if (-not [Environment]::Is64BitOperatingSystem -or $env:PROCESSOR_ARCHITECTURE -ne 'AMD64') {
  Fail "no build of $tool for $env:PROCESSOR_ARCHITECTURE"
}

function Get-Header($reply, [string] $name) {
  try {
    $values = $null
    if ($reply.Headers.TryGetValues($name, [ref] $values)) { return @($values)[0] }
    return $null
  } catch {
    return $reply.Headers[$name]
  }
}

function Get-NewestVersion {
  $url = "$apiBase/repos/$repository/git/matching-refs/tags/$tool-v"
  try {
    $response = Invoke-WebRequest -UseBasicParsing -Uri $url -Headers @{ Accept = 'application/vnd.github+json' }
  } catch {
    $reply = $_.Exception.Response
    if ($null -eq $reply) { Fail "GitHub cannot be reached ($url): check the network, or set FIBER_VERSION" }
    $status = [int] $reply.StatusCode
    $remaining = Get-Header $reply 'X-RateLimit-Remaining'
    if (($status -eq 403 -or $status -eq 429) -and "$remaining" -eq '0') {
      $reset = Get-Header $reply 'X-RateLimit-Reset'
      Fail "GitHub limits the requests of this network, and resets the limit at the Unix time ${reset}: try again then, or set FIBER_VERSION to the version to install"
    }
    if ($status -eq 404) { Fail "$repository has no release of $tool" }
    Fail "GitHub answered HTTP $status for the releases of ${repository}: try again later, or set FIBER_VERSION"
  }
  $text = if ($response.Content -is [byte[]]) { [Text.Encoding]::UTF8.GetString($response.Content) } else { $response.Content }
  $versions = foreach ($ref in ($text | ConvertFrom-Json)) {
    if ($ref.ref -match "^refs/tags/$tool-v(\d+\.\d+\.\d+)$") { [version] $Matches[1] }
  }
  $newest = $versions | Sort-Object | Select-Object -Last 1
  if ($null -eq $newest) { Fail "$repository has no release of $tool yet" }
  return $newest.ToString()
}

if (-not $version) { $version = Get-NewestVersion }
if ($version.StartsWith("$tool-v")) { $version = $version.Substring("$tool-v".Length) }
$version = $version.TrimStart('v')
$tag = "$tool-v$version"
$archive = "$tool-windows-x64.zip"

$work = Join-Path ([IO.Path]::GetTempPath()) ([Guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $work | Out-Null
try {
  Write-Host "Downloading $tool $version for windows-x64..."
  foreach ($name in @('SHA256SUMS', $archive)) {
    try {
      Invoke-WebRequest -UseBasicParsing -Uri "$downloadBase/$tag/$name" -OutFile (Join-Path $work $name)
    } catch {
      Fail "$name cannot be downloaded from $downloadBase/${tag}: check that the release $tag exists and has a build for windows-x64"
    }
  }

  $expected = $null
  foreach ($line in Get-Content (Join-Path $work 'SHA256SUMS')) {
    $parts = $line -split '\s+'
    if ($parts.Count -ge 2 -and $parts[1] -eq $archive) { $expected = $parts[0] }
  }
  if (-not $expected) { Fail "the release $tag has no build for windows-x64" }
  $archivePath = Join-Path $work $archive
  $actual = (Get-FileHash -Algorithm SHA256 -Path $archivePath).Hash.ToLowerInvariant()
  if ($actual -ne $expected) { Fail "$archive does not match its SHA-256 in SHA256SUMS; nothing was installed" }

  $bundle = Join-Path $work 'bundle'
  Expand-Archive -Path $archivePath -DestinationPath $bundle
  if (-not (Test-Path (Join-Path $bundle "bin\$tool.exe"))) {
    Fail "$archive holds no bin\$tool.exe; nothing was installed"
  }

  $stamp = [DateTime]::UtcNow.Ticks
  foreach ($folder in @('lib', 'bin')) {
    $source = Join-Path $bundle $folder
    if (-not (Test-Path $source)) { continue }
    foreach ($file in Get-ChildItem -Path $source -File -Recurse) {
      $relative = $file.FullName.Substring($bundle.Length + 1)
      $destination = Join-Path $root $relative
      New-Item -ItemType Directory -Force -Path (Split-Path $destination) | Out-Null
      if (Test-Path $destination) {
        Rename-Item -Path $destination -NewName ((Split-Path $destination -Leaf) + ".$stamp.old")
      }
      Move-Item -Path $file.FullName -Destination $destination
    }
  }
} finally {
  Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
}

$bin = Join-Path $root 'bin'
$installed = & (Join-Path $bin "$tool.exe") --version
Write-Host "$tool $installed is installed in $bin\$tool.exe."

$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
if (-not (($userPath -split ';') -contains $bin)) {
  [Environment]::SetEnvironmentVariable('Path', "$bin;$userPath", 'User')
  Write-Host "$bin is added to your PATH: open a new terminal to use $tool."
}
