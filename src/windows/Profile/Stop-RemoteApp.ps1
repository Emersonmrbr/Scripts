function Stop-RemoteApp {
  param(
    [ValidateSet('AnyDesk', 'TeamViewer')]
    [string[]]$App = @('AnyDesk', 'TeamViewer')
  )
  try {
    Start-Process pwsh -Verb RunAs -WindowStyle Hidden -Wait `
      -ArgumentList '-NoProfile', '-Command', "Stop-Service -Name $($App -join ',') -Force -ErrorAction Stop"
  }
  catch {
    Write-Status -Message "UAC declined or elevation failed: $($_.Exception.Message)" -Type "ERROR"; return
  }
  $running = Get-Service -Name $App | Where-Object Status -ne 'Stopped'
  if ($running) {
    Write-Status -Message "Still running: $($running.Name -join ', ')." -Type "ERROR"
  }
  else {
    Write-Status -Message "$($App -join ' and ') turned off." -Type "INFO"
  }
}
