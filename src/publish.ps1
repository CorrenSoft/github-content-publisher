param(
  [Parameter(Mandatory = $true)][ValidateSet('annotation', 'pull-request', 'summary', 'check-run')]
  [string]$Channel,
  [Parameter(Mandatory = $true)][ValidateSet('add', 'upsert', 'replace', 'append')]
  [string]$Mode,
  [string]$AppendSeparator = "",
  [string]$Body,
  [string]$BodyFile,
  [bool]$FailOnError = $true,
  [bool]$GarbageCollector = $false,
  [string]$MarkerId,
  [string]$PrNumber
)

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $scriptRoot 'helpers.ps1')
. (Join-Path $scriptRoot 'annotation.ps1')
. (Join-Path $scriptRoot 'summary.ps1')
. (Join-Path $scriptRoot 'pull-request.ps1')
. (Join-Path $scriptRoot 'check-run.ps1')

try {
  switch ($Channel) {
    'annotation' { Publish-Annotation }
    'check-run' { Publish-CheckRun }
    'pull-request' { Publish-PR }
    'summary' { Publish-Summary }
    default { Write-ErrorOrWarning "Unknown channel '$Channel'" }
  }
}
catch {
  if ($FailOnError) {
    throw $_
  }

  Write-Warning $_
}
