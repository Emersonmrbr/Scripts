function vmst {
  <#
    .SYNOPSIS
    Starts a Hyper-V VM and connects to it using vmconnect.
    .EXAMPLE
    vmst <Tab>, <Tab>, <Tab>, ....      # VM -> start the VM and connect to it
    #>
  param(
    [Parameter(Mandatory, Position = 0, ValueFromRemainingArguments)]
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
  foreach ($n in $Name) {
    try {
      $vm = Get-VM -Name $n -ErrorAction Stop
      if ($vm.State -ne 'Running') {
        Write-Status -Message "Starting $($vm.Name)..." -Type "INFO"
        Start-VM -VM $vm -ErrorAction Stop
      }
      else {
        Write-Status -Message "$($vm.Name) is already running." -Type "OK"
      }
      vmc $vm.Name
    }
    catch {
      Write-Status -Message "${n}: $($_.Exception.Message)" -Type "ERROR"
    }
  }
}
