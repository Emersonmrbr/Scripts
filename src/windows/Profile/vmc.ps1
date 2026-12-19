function vmc {
  <#
    .SYNOPSIS
    Connects a Hyper-V VM using vmconnect.
    .EXAMPLE
    vmc <Tab>, <Tab>, <Tab>, ...  # VM -> connect to the VM using vmconnect
    #>
  param(
    [Parameter(Position = 0, ValueFromRemainingArguments)]
    [ArgumentCompleter({
        param($cmd, $param, $word)
        try {
          Get-VM -ErrorAction Stop |
          Where-Object Name -like "$($word.Trim('"', "'"))*" |
          ForEach-Object {
            $n = if ($_.Name -match '\s') { "'$($_.Name)'" } else { $_.Name }
            [System.Management.Automation.CompletionResult]::new($n, $_.Name, 'ParameterValue', $_.State.ToString())
          }
        }
        catch {
          Write-Status -Message "Error completing VM name: $($_.Exception.Message)" -Type "ERROR"
        }
      })]
    [string[]]$Name
  )
  if ($Name) {
    foreach ($n in $Name) {
      Start-Process vmconnect.exe -ArgumentList "localhost `"$n`"" -Verb RunAs
      Write-Status -Message "Connecting to $n..." -Type "INFO"
    }
  }
  else {
    Start-Process vmconnect.exe -Verb RunAs
    Write-Status -Message "Connecting to VM..." -Type "INFO"
  }
}
