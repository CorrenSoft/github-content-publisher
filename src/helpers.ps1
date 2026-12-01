function Invoke-GhApi {
  param([string]$Method, [string]$Route, [hashtable]$Fields)
  $arguments = @('api', $Route, '--method', $Method, '--header', 'Accept: application/vnd.github+json')
  if ($Fields) {
    foreach ($k in $Fields.Keys) {
      $v = $Fields[$k]
      if ($null -ne $v) { $arguments += @('--field', "$k=$v") }
    }
  }

  $json = & gh @arguments 2>&1
  if ($LASTEXITCODE -ne 0) {
    Write-ErrorOrWarning "gh api failed ($Method $Route):`n$json"
    return $null
  }
  if ($json -and ($json.Trim().StartsWith('{') -or $json.Trim().StartsWith('['))) {
    return ($json | ConvertFrom-Json)
  }
  return $null
}

function Read-Body {
  if ($Body -and $Body.Trim().Length -gt 0) { return $Body }
  if ($BodyFile) {
    if (-not (Test-Path -Path $BodyFile)) { Write-ErrorOrWarning "body-file '$BodyFile' not found"; return "" }
    return (Get-Content -Raw -Path $BodyFile)
  }
  return ""
}

function Write-ErrorOrWarning {
  param([string]$Message)
  if ($FailOnError) { throw $Message } else { Write-Warning $Message }
}

function Write-OutputVar {
  param([string]$Name, [string]$Value)
  if (-not [string]::IsNullOrEmpty($env:GITHUB_OUTPUT)) {
    "$Name=$Value" | Out-File -FilePath $env:GITHUB_OUTPUT -Append -Encoding UTF8
  }
}
