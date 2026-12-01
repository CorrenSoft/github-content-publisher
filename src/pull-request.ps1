function Add-Marker {
  param([string]$Content)
  $marker = Get-MarkerLine
  return "$marker`n$Content"
}

function Find-PRCommentByMarker {
  param([int]$Number, [string]$Marker)
  Write-Host "Looking for comments in $Number with $Marker."
  $page = 1; $per = 100
  $found = $null
  $dups = @()
  while ($true) {
    $route = "repos/$env:GITHUB_REPOSITORY/issues/$Number/comments?per_page=$per&page=$page"
    $items = Invoke-GhApi -Method 'GET' -Route $route -Fields @{}

    if ($null -eq $items) { break }

    foreach ($c in $items) {
      if ($c.body -and $c.body.StartsWith($Marker)) {
        if ($found) {
          $dups += $c
        }
        else {
          $found = $c
          Write-Host "Found comment $($found.id)."
        }
      }
    }
    if ($items.Count -lt $per) { break }
    $page++
  }

  Write-Host "Found $($dups.Length) duplicated."
  return $found, $dups
}

function Get-EventPayload {
  $content = $null
  if (Test-Path -Path $env:GITHUB_EVENT_PATH) {
    try {
      $content = (Get-Content -Raw -Path $env:GITHUB_EVENT_PATH | ConvertFrom-Json -Depth 10)
    }
    catch {
      Write-ErrorOrWarning "Unable to retrieve the event details: $_"
    }
  }
  return $content
}

function Get-MarkerLine {
  if ($MarkerId) {
    $id = $MarkerId
  }
  else {
    $id = "WORKFLOW: $env:GITHUB_REPOSITORY"
  }
  return "<!-- content-publisher: $id -->"
}

function Publish-PR {
  Write-Host "::group::PullRequest"

  $raw = Read-Body

  if ([string]::IsNullOrEmpty($raw)) {
    Write-ErrorOrWarning "Empty body for pull-request"
    Write-OutputVar 'published' 'false'
    Write-OutputVar 'channel' 'pull-request'
    return
  }

  if ($PrNumber) {
    $pr = $PrNumber
  }
  else {
    if ($env:GITHUB_EVENT_NAME -in @('pull_request', 'pull_request_target')) {
      $payload = Get-EventPayload
      $pr = $payload.number
    }
  }
  if (-not $pr) {
    Write-ErrorOrWarning "Cannot resolve PR number. Pass 'pr-number'."
    Write-OutputVar 'published' 'false'
    Write-OutputVar 'channel' 'pull-request'
    return
  }

  $createBody = Add-Marker $raw
  if ($Mode -eq 'add') {
    $created = Invoke-GhApi -Method 'POST' -Route "repos/$env:GITHUB_REPOSITORY/issues/$pr/comments" -Fields @{ 'body' = $createBody }
    if ($created) {
      Write-OutputVar 'published' 'true'
      Write-OutputVar 'resource-id' "$($created.id)"
    }
    else {
      Write-OutputVar 'published' 'false'
    }
    Write-OutputVar 'channel' 'pull-request'
    Write-OutputVar 'mode-effective' 'add'
    return
  }

  $marker = Get-MarkerLine
  $found, $duplicates = Find-PRCommentByMarker -Number $pr -Marker $marker

  if ($GarbageCollector -eq $True) {
    Write-Host "Garbage collector active and $($duplicates.Length) to delete."
    foreach ($d in $duplicates) {
      Write-Host "Deleting $($d.id)"
      $rsp = Invoke-GhApi -Method 'DELETE' -Route "repos/$env:GITHUB_REPOSITORY/issues/comments/$($d.id)" -Fields @{}
      Write-Host $rsp
    }
  }

  $rsp = $null
  switch ($Mode) {
    'upsert' {
      if ($found) {
        Write-Host "Editing Comment."
        $rsp = Invoke-GhApi -Method 'PATCH' -Route "repos/$env:GITHUB_REPOSITORY/issues/comments/$($found.id)" -Fields @{ 'body' = $createBody }
      }
      else {
        Write-Host "Inserting Comment."
        $rsp = Invoke-GhApi -Method 'POST' -Route "repos/$env:GITHUB_REPOSITORY/issues/$pr/comments" -Fields @{ 'body' = $createBody }
      }
      if ($rsp) {
        Write-OutputVar 'resource-id' "$($rsp.id)"
        Write-OutputVar 'published' 'true'
      }
      else {
        Write-OutputVar 'published' 'false'
      }
      Write-OutputVar 'mode-effective' 'upsert'
    }
    'replace' {
      Write-Host "Replacing Comment."
      if ($found) {
        Invoke-GhApi -Method 'DELETE' -Route "repos/$env:GITHUB_REPOSITORY/issues/comments/$($found.id)" -Fields @{}
      }
      $rsp = Invoke-GhApi -Method 'POST' -Route "repos/$env:GITHUB_REPOSITORY/issues/$pr/comments" -Fields @{ 'body' = $createBody }
      if ($rsp) {
        Write-OutputVar 'resource-id' "$($rsp.id)"
        Write-OutputVar 'published' 'true'
      }
      else {
        Write-OutputVar 'published' 'false'
      }
      Write-OutputVar 'mode-effective' 'replace'
    }
    'append' {
      if ($found) {
        $existing = $found.body
        if ([string]::IsNullOrEmpty($AppendSeparator)) {
          $separator = "`n`n---`n`n"
        }
        else {
          $separator = $AppendSeparator
        }
        $newBody = "$existing$separator$raw"
        $rsp = Invoke-GhApi -Method 'PATCH' -Route "repos/$env:GITHUB_REPOSITORY/issues/comments/$($found.id)" -Fields @{ 'body' = $newBody }
      }
      else {
        $rsp = Invoke-GhApi -Method 'POST' -Route "repos/$env:GITHUB_REPOSITORY/issues/$pr/comments" -Fields @{ 'body' = $createBody }
      }
      if ($rsp) {
        Write-OutputVar 'resource-id' "$($rsp.id)"
        Write-OutputVar 'published' 'true'
      }
      else {
        Write-OutputVar 'published' 'false'
      }
      Write-OutputVar 'mode-effective' 'append'
    }
    default {
      Write-ErrorOrWarning "Unsupported mode '$Mode' for pull-request"
    }
  }

  Write-OutputVar 'channel' 'pull-request'
  Write-Host "::endgroup::"
}
