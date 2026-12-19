function Industry {
  <#
    .SYNOPSIS
    Sets the power plan to the industry-specific configuration.
    .EXAMPLE
    Industry # Sets the power plan to the industry-specific configuration
  #>
  & powercfg /SETACTIVE 565cb0d5-0a34-4903-9e13-e8c38c4bab4b
  $actualScheme = (powercfg /GETACTIVESCHEME)
  Write-Status -Message "Current power scheme: $actualScheme" -Type "INFO"
}
