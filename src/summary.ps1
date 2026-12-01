function Publish-Summary {
  $content = Read-Body

  if ([string]::IsNullOrEmpty($content)) {
    Write-ErrorOrWarning "Empty body for summary"
    Write-OutputVar -Name 'published' -Value 'false'
    Write-OutputVar -Name 'channel' -Value 'summary'
    return
  }

  if (-not $env:GITHUB_STEP_SUMMARY) {
    Write-ErrorOrWarning "GITHUB_STEP_SUMMARY not available"
    Write-OutputVar -Name 'published' -Value 'false'
    Write-OutputVar -Name 'channel' -Value 'summary'
    return
  }

  $content | Out-File -FilePath $env:GITHUB_STEP_SUMMARY -Append -Encoding UTF8

  Write-OutputVar -Name 'published' -Value 'true'
  Write-OutputVar -Name 'channel' -Value 'summary'
  Write-OutputVar -Name 'mode-effective' -Value 'upsert'
}
