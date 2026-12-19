function vmca {
  <#
    .SYNOPSIS
    Connects a Hyper-V VM network adapter to a virtual switch.
    .EXAMPLE
    vmca <Tab> <Tab> <Tab>      # VM -> adapter of that VM -> switch
    #>
  [CmdletBinding()]
  param(
    # VM name(s) - tab completes all Hyper-V VMs
    [Parameter(Mandatory, Position = 0)]
    [ArgumentCompleter({
        param($cmd, $param, $word, $ast, $bound)
        $w = $word.Trim('"', "'")
        Get-VM -ErrorAction SilentlyContinue |
        Where-Object Name -like "$w*" |
        ForEach-Object {
          $n = if ($_.Name -match '\s') { "'$($_.Name)'" } else { $_.Name }
          [System.Management.Automation.CompletionResult]::new($n, $_.Name, 'ParameterValue', "$($_.Name) [$($_.State)]")
        }
      })]
    [string[]]$Name,

    # Adapter name - tab completes adapters of the VM(s) already typed in -Name
    [Parameter(Mandatory, Position = 1)]
    [ArgumentCompleter({
        param($cmd, $param, $word, $ast, $bound)
        if (-not $bound.ContainsKey('Name')) { return }
        $w = $word.Trim('"', "'")
        @($bound['Name']) | ForEach-Object {
          Get-VMNetworkAdapter -VMName $_ -ErrorAction SilentlyContinue
        } | Where-Object Name -like "$w*" |
        Group-Object Name |
        ForEach-Object {
          $a = $_.Group[0]
          $n = if ($a.Name -match '\s') { "'$($a.Name)'" } else { $a.Name }
          $sw = if ($a.SwitchName) { $a.SwitchName } else { '<disconnected>' }
          [System.Management.Automation.CompletionResult]::new($n, $a.Name, 'ParameterValue', "$($a.Name) -> $sw ($($a.MacAddress))")
        }
      })]
    [string]$AdapterName,

    # Switch name - tab completes all virtual switches
    [Parameter(Mandatory, Position = 2)]
    [ArgumentCompleter({
        param($cmd, $param, $word, $ast, $bound)
        $w = $word.Trim('"', "'")
        Get-VMSwitch -ErrorAction SilentlyContinue |
        Where-Object Name -like "$w*" |
        ForEach-Object {
          $n = if ($_.Name -match '\s') { "'$($_.Name)'" } else { $_.Name }
          [System.Management.Automation.CompletionResult]::new($n, $_.Name, 'ParameterValue', "$($_.Name) [$($_.SwitchType)]")
        }
      })]
    [string]$SwitchName,

    # Open vmconnect after connecting the adapter
    [switch]$ConnectConsole
  )

  if (-not (Get-VMSwitch -Name $SwitchName -ErrorAction SilentlyContinue)) {
    Write-Status "Switch '$SwitchName' not found." -Type "ERROR"
    return
  }

  foreach ($vmName in $Name) {
    try {
      $vm = Get-VM -Name $vmName -ErrorAction Stop
      $adapters = @(Get-VMNetworkAdapter -VM $vm -Name $AdapterName -ErrorAction Stop)
      if ($adapters.Count -gt 1) {
        Write-Warning "[$($vm.Name)] $($adapters.Count) adapters named '$AdapterName' - all will be connected. Rename them with Rename-VMNetworkAdapter to target one."
      }
      foreach ($adapter in $adapters) {
        if ($adapter.SwitchName -eq $SwitchName) {
          Write-Status -Message "[$($vm.Name)] '$AdapterName' already connected to '$SwitchName'." -Type "OK"
          continue
        }
        $from = if ($adapter.SwitchName) { $adapter.SwitchName } else { '<disconnected>' }
        Write-Status -Message "[$($vm.Name)] '$AdapterName': $from -> $SwitchName" -Type "INFO"
        $adapter | Connect-VMNetworkAdapter -SwitchName $SwitchName -ErrorAction Stop
        Write-Status -Message "[$($vm.Name)] Connected successfully." -Type "OK"
      }
      if ($ConnectConsole) {
        Write-Status -Message "[$($vm.Name)] Launching VM console..." -Type "INFO"
        vmc $vm.Name
      }
    }
    catch {
      $msg = $_.Exception.Message
      if ($msg -like "*access denied*" -or $msg -like "*permission*") {
        Write-Status -Message "[$vmName] Access denied - run PowerShell as Administrator." -Type "ERROR"
      }
      else {
        Write-Status -Message "[$vmName] $msg" -Type "WARNING"
      }
    }
  }
}
