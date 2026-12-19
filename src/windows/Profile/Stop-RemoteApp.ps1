function Stop-RemoteApp {
  <#
  .SYNOPSIS
    Para um aplicativo remoto (AnyDesk, TeamViewer ou RustDesk) via serviço do Windows.
  .DESCRIPTION
    1. Solicita elevação/UAC para parar o serviço do aplicativo remoto
    2. Verifica se o serviço foi parado corretamente
    Sem -App, para todos. Serviços não instalados são ignorados.
  .EXAMPLE
    Stop-RemoteApp   # para AnyDesk, TeamViewer e RustDesk
  .EXAMPLE
    Stop-RemoteApp -App AnyDesk
  .EXAMPLE
    Stop-RemoteApp -App AnyDesk, TeamViewer
  #>
  param(
    [ValidateSet('AnyDesk', 'TeamViewer', 'RustDesk')]
    [string[]]$App = @('AnyDesk', 'TeamViewer', 'RustDesk')
  )
  $installed = @(Get-Service -Name $App -ErrorAction SilentlyContinue).Name
  $missing = $App | Where-Object { $_ -notin $installed }
  if ($missing) {
    Write-Status -Message "Not installed, skipped: $($missing -join ', ')." -Type "WARNING"
  }
  if (-not $installed) { return }
  try {
    Start-Process pwsh -Verb RunAs -WindowStyle Hidden -Wait `
      -ArgumentList '-NoProfile', '-Command', "Stop-Service -Name $($installed -join ',') -Force -ErrorAction Stop"
  }
  catch {
    Write-Status -Message "UAC declined or elevation failed: $($_.Exception.Message)" -Type "ERROR"; return
  }
  $running = Get-Service -Name $installed | Where-Object Status -ne 'Stopped'
  if ($running) {
    Write-Status -Message "Still running: $($running.Name -join ', ')." -Type "ERROR"
  }
  else {
    Write-Status -Message "$($installed -join ', ') turned off." -Type "OK"
  }
}
