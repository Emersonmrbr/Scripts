function Start-RemoteApp {
  <#
  .SYNOPSIS
    Inicia um aplicativo remoto (AnyDesk, TeamViewer ou RustDesk) via serviço do Windows.
  .DESCRIPTION
    1. Solicita elevação/UAC para iniciar o serviço do aplicativo remoto
    2. Verifica se o serviço foi iniciado corretamente
  .EXAMPLE
    Start-RemoteApp -App AnyDesk
  .EXAMPLE
    Start-RemoteApp -App TeamViewer
  .EXAMPLE
    Start-RemoteApp -App RustDesk
  #>
  param(
    [Parameter(Mandatory)]
    [ValidateSet('AnyDesk', 'TeamViewer', 'RustDesk')]
    [string]$App
  )
  if (-not (Get-Service -Name $App -ErrorAction SilentlyContinue)) {
    Write-Status -Message "$App service is not installed." -Type "ERROR"; return
  }
  try {
    Start-Process pwsh -Verb RunAs -WindowStyle Hidden -Wait `
      -ArgumentList '-NoProfile', '-Command', "Start-Service -Name $App -ErrorAction Stop"
  }
  catch {
    Write-Status -Message "UAC declined or elevation failed: $($_.Exception.Message)" -Type "ERROR"; return
  }
  if ((Get-Service -Name $App).Status -eq 'Running') {
    Write-Status -Message "$App turned on." -Type "OK"
  }
  else {
    Write-Status -Message "$App did not start." -Type "ERROR"
  }
}
