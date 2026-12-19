function Start-RemoteApp {
  param(
    [Parameter(Mandatory)]
    [ValidateSet('AnyDesk', 'TeamViewer')]
    [string]$App
  )
  try {
    Start-Process pwsh -Verb RunAs -WindowStyle Hidden -Wait `
      -ArgumentList '-NoProfile', '-Command', "Start-Service -Name $App -ErrorAction Stop"
  }
  catch {
    Write-Status -Message "UAC declined or elevation failed: $($_.Exception.Message)" -Type "ERROR"; return
  }
  if ((Get-Service -Name $App).Status -eq 'Running') {
    Write-Status -Message "$App turned on." -Type "INFO"
  }
  else {
    Write-Status -Message "$App did not start." -Type "ERROR"
  }
}
