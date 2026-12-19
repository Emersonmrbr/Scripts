function Help {
  <#
    .SYNOPSIS
    Gets help information for the available commands in this profile.
    .EXAMPLE
    Help   # Display help information for the available commands in this profile
    #>
  param(
    [switch]$upall,
    [switch]$vmohdd,
    [switch]$vmc,
    [switch]$vmst,
    [switch]$vmsp,
    [switch]$vmca,
    [switch]$clearPc,
    [switch]$startremoteapp,
    [switch]$stopremoteapp,
    [switch]$optimizedockerdisk,
    [switch]$rustdeskserver
  )

  if ($upall) {
    Write-Status -Message "upall -Autoreboot" -Type "INFO" 
    Write-Status -Message "upall -Verbose" -Type "INFO"
  }
  elseif ($vmohdd) {
    Write-Status -Message "vmohdd - Compact VHDs of all turned-off Hyper-V VMs" -Type "INFO"
  }
  elseif ($vmc) {
    Write-Status -Message "vmc <Tab>, <Tab>, <Tab>, ... VM -> connect to the VM using vmconnect.exe" -Type "INFO"
  }
  elseif ($vmst) {
    Write-Status -Message "vmst <Tab>, <Tab>, <Tab>, ....  VM -> start the VM and connect to it" -Type "INFO"
  }
  elseif ($vmsp) {
    Write-Status -Message "vmsp <Tab>  VM -> stop the VM (with options to force stop or stop all running VMs)" -Type "INFO"
  }
  elseif ($vmca) {
    Write-Status -Message "vmca <Tab> <Tab> <Tab> VM -> adapter of that VM -> switch" -Type "INFO"
  }
  elseif ($clearPc) {
    Write-Status -Message "clear-pc - Clears temporary files on the local machine, including $env:TEMP and C:\Windows\Temp." -Type "INFO"
  }
  elseif ($startremoteapp) {
    Write-Status -Message "Start-RemoteApp - Starts a remote application session." -Type "INFO"
  }
  elseif ($stopremoteapp) {
    Write-Status -Message "Stop-RemoteApp - Stops a remote application session." -Type "INFO"
  }
  elseif ($optimizedockerdisk) {
    Write-Status -Message "Optimize-DockerDisk - Optimizes the Docker disk usage." -Type "INFO"
  }
  elseif ($rustdeskserver) {
    Write-Status -Message "rustdesk-server on | off | status - Turns the RustDesk server on Azure on/off or shows its state and cost." -Type "INFO"
  }
  else {
    Write-Status -Message "upall - Updates all system components including winget packages, Microsoft Store apps, and Windows updates." -Type "INFO"
    Write-Status -Message "vmohdd - Compacts the virtual hard disks (VHDs) of all turned-off Hyper-V VMs." -Type "INFO"
    Write-Status -Message "vmc - Connects a Hyper-V VM using vmconnect." -Type "INFO"
    Write-Status -Message "vmst - Starts a Hyper-V VM and connects to it using vmconnect." -Type "INFO"
    Write-Status -Message "vmsp - Stops a running Hyper-V VM, with options to force stop or stop all running VMs." -Type "INFO"
    Write-Status -Message "vmca - Connects a Hyper-V VM network adapter to a virtual switch." -Type "INFO"
    Write-Status -Message "clear-pc - Clears temporary files on the local machine, including $env:TEMP and C:\Windows\Temp." -Type "INFO"
    Write-Status -Message "Start-RemoteApp - Starts a remote application session." -Type "INFO"
    Write-Status -Message "Stop-RemoteApp - Stops a remote application session." -Type "INFO"
    Write-Status -Message "Optimize-DockerDisk - Optimizes the Docker disk usage." -Type "INFO"
    Write-Status -Message "rustdesk-server - Turns the RustDesk server on Azure on/off or shows its state and cost." -Type "INFO"
    Write-Status -Message "help - Displays this help information." -Type "INFO"
  }
}
