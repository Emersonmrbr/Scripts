function vmsp {
  <#
    .SYNOPSIS
    Stops a running Hyper-V VM, with options to force stop or stop all running VMs.
    .EXAMPLE
    vmsp <Tab>  # VM -> stop the VM (with options to force stop or stop all running VMs)
    #>
  param(
    [Parameter(Position = 0, ValueFromRemainingArguments)]
    [ArgumentCompleter({
        param($cmd, $param, $word)
        try {
          Get-VM -ErrorAction Stop |
          Where-Object { $_.State -ne 'Off' -and $_.Name -like "$($word.Trim('"', "'"))*" } |
          ForEach-Object {
            $n = if ($_.Name -match '\s') { "'$($_.Name)'" } else { $_.Name }
            [System.Management.Automation.CompletionResult]::new($n, $_.Name, 'ParameterValue', $_.State.ToString())
          }
        }
        catch {
          Write-Status -Message "Error completing VM name: $($_.Exception.Message)" -Type "ERROR"
        }
      })]
    [string[]]$Name,
    [switch]$Force,
    [switch]$All
  )
  if ($All) {
    $Name = (Get-VM | Where-Object State -ne 'Off').Name
    if (-not $Name) { Write-Status -Message 'No VMs are running.' -Type "INFO"; return }
  }
  elseif (-not $Name) {
    Write-Status -Message 'Provide the name of the VM(s) or use -All.' -Type "WARNING"; return
  }
  foreach ($n in $Name) {
    try {
      $vm = Get-VM -Name $n -ErrorAction Stop
      if ($vm.State -eq 'Off') {
        Write-Status -Message "$($vm.Name) is already off." -Type "OK"
        continue
      }
      if ($Force) {
        Write-Status -Message "Cutting power to $($vm.Name)..." -Type "WARNING"
        Stop-VM -VM $vm -TurnOff -Force -ErrorAction Stop
      }
      else {
        Write-Status -Message "Shutting down $($vm.Name)..." -Type "INFO"
        Stop-VM -VM $vm -Force -ErrorAction Stop
      }
    }
    catch {
      Write-Status -Message "${n}: $($_.Exception.Message)" -Type "ERROR"
    }
  }
}
