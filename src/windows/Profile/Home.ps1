function Home {
  <#
    .SYNOPSIS
    Sets the power plan to the home-specific configuration.
    .EXAMPLE
    Home # Sets the power plan to the home-specific configuration
  #>
  & powercfg /SETACTIVE 196c5dd9-3699-47e9-a81c-b75f5631d40e
  $actualScheme = (powercfg /GETACTIVESCHEME)
  Write-Status -Message "Current power scheme: $actualScheme" -Type "INFO"
}
