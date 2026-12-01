function Publish-CheckRun {
  Write-Host "::group::CheckRun"

  $summary = Read-Body
  if ([string]::IsNullOrEmpty($summary)) {
    Write-ErrorOrWarning "Empty body for check-run."
    Write-OutputVar 'published' 'false'
    Write-OutputVar 'channel' 'check-run'
    return
  }

  $jobs = Invoke-GhApi -Method 'GET' -Route "repos/$env:GITHUB_REPOSITORY/actions/runs/$env:GITHUB_RUN_ID/attempts/$env:GITHUB_RUN_ATTEMPT/jobs"

  if ($null -eq $jobs) {
    Write-ErrorOrWarning "Failed to retrieve current job."
    Write-OutputVar 'published' 'false'
    Write-OutputVar 'channel' 'check-run'
    return
  }

  if ($null -eq $jobs.jobs -or $jobs.jobs.Count -eq 0) {
    Write-ErrorOrWarning "No jobs found for the current workflow run."
    Write-OutputVar 'published' 'false'
    Write-OutputVar 'channel' 'check-run'
    return
  }

  $match = $jobs.jobs |
  Where-Object {
    (($_.name.ToLower()) -eq ($env:GITHUB_JOB.ToLower()))
  } |
  Select-Object -First 1

  if ($match) {
    $job_id = $match.id
  }
  else {
    $job_id = $jobs.jobs[0].id
  }

  $crt = Invoke-GhApi -Method 'PATCH' -Route "repos/$env:GITHUB_REPOSITORY/check-runs/$job_id" -Fields @{
    "output[title]" = $summary
    "output[summary]" = $summary
  }

  if ($crt) {
    Write-OutputVar 'published' 'true'
    Write-OutputVar 'resource-id' "$($crt.id)"
  }
  else {
    Write-OutputVar 'published' 'false'
  }

  Write-OutputVar 'channel' 'check-run'
  Write-OutputVar 'mode-effective' 'upsert'
  Write-Host "::endgroup::"
}
