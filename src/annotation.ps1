function Publish-Annotation {
  [string]$content = Read-Body

  if ([string]::IsNullOrEmpty($content)) {
    Write-ErrorOrWarning "Empty body for Annotation"
    Write-OutputVar -Name 'published' -Value 'false'
    Write-OutputVar -Name 'channel' -Value 'annotation'
    return
  }

  $content = $content.ReplaceLineEndings("%0A")
  Write-Output "::notice::$content"

  Write-OutputVar -Name 'published' -Value 'true'
  Write-OutputVar -Name 'channel' -Value 'annotation'
  Write-OutputVar -Name 'mode-effective' -Value 'upsert'
}
