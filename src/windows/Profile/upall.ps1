function upall {
  <#
    .SYNOPSIS
    Updates all system components including winget packages, Microsoft Store apps, and Windows updates.
    .EXAMPLE
    upall   # Update all system components
    #>
  param(
    [switch]$WingetUpdate,
    [switch]$MicrosoftStoreUpdates,
    [switch]$WindowsUpdates,
    [switch]$Autoreboot,
    [switch]$Verbose
  )

  $params = @()
  if ($Verbose) { $params += "--verbose-logs" }

  if ($wingetUpdate) {

    winget source update @params

    if ($LASTEXITCODE -ne 0) {
      Write-Status -Message "Error updating winget sources: $LASTEXITCODE" -Type "ERROR"
    }
    else {
      Write-Status -Message "Winget sources updated successfully." -Type "INFO"
    }

    winget upgrade --all --accept-package-agreements --accept-source-agreements --include-unknown @params

    if ($LASTEXITCODE -ne 0) {
      Write-Status -Message "Error updating winget packages: $LASTEXITCODE" -Type "ERROR"
    }
    else {
      Write-Status -Message "Winget packages updated successfully. " -Type "INFO"
    }
  }
  
  if ($MicrosoftStoreUpdates) {

    microsoftstore updates --apply

    if ($LASTEXITCODE -ne 0) {
      Write-Status -Message "Error updating Microsoft Store apps: $LASTEXITCODE" -Type "ERROR"
    }
    else {
      Write-Status -Message "Microsoft Store apps updated successfully." -Type "INFO"
    }
  }

  if ($WindowsUpdates) {
    Get-WindowsUpdate -ComputerName localhost -Install -AcceptAll -ForceInstall -Autoreboot:$Autoreboot -Verbose:$Verbose

    if ($LASTEXITCODE -ne 0) {
      Write-Status -Message "Error updating Windows updates: $LASTEXITCODE" -Type "ERROR"
    }
    else {
      Write-Status -Message "Windows updates installed successfully." -Type "INFO"
    }
  }

  if (-not $WingetUpdate -and -not $MicrosoftStoreUpdates -and -not $WindowsUpdates) {
    Write-Status -Message "No update options specified." -Type "WARNING"
  }

}
