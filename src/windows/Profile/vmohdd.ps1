function vmohdd {
  <#
    .SYNOPSIS
    Compacts the virtual hard disks (VHDs) of all turned-off Hyper-V VMs.
    .EXAMPLE
    vmohdd # Compact VHDs of all turned-off Hyper-V VMs
    #>
  Get-VM | 
  Where-Object State -eq 'Off' |
  ForEach-Object {
    Get-VMHardDiskDrive -VMName $_.Name |
    ForEach-Object {
      try {
        $vhdBefore = Get-VHD -Path $_.Path | Select-Object Path, FileSize, Size
        if ($vhdBefore.Size -ne 0) {
          Write-Status -Message "Before: $([math]::Round($vhdBefore.FileSize / 1GB, 4)) GB" -Type "INFO"
        }
        else {
          Write-Status -Message "Before: $vhdBefore.FileSize" -Type "INFO"
        }
        Write-Status -Message "Compacting $($_.Path)" -Type "INFO"
        Optimize-VHD -Path $_.Path -Mode Full
        $vhdAfter = Get-VHD -Path $_.Path | Select-Object Path, FileSize, Size
        if ($vhdAfter.Size -ne 0) {
          Write-Status -Message "After: $([math]::Round($vhdAfter.FileSize / 1GB, 4)) GB" -Type "INFO"
        }
        else {
          Write-Status -Message "After: $vhdAfter.FileSize" -Type "INFO"
        }
        if ($vhdBefore.Size -ne 0 -and $vhdAfter.Size -ne 0) {
          Write-Status -Message "Saved: $([math]::Round(($vhdBefore.FileSize - $vhdAfter.FileSize) / 1GB, 4)) GB" -Type "INFO"
        }
        else {
          Write-Status -Message "Saved: $([math]::Round(($vhdBefore.FileSize - $vhdAfter.FileSize) , 4)) GB" -Type "INFO"
        }
      }
      catch {
        Write-Status -Message "Error compacting VHD $($_.Path): $($_.Exception.Message)" -Type "ERROR"
      }
    }
  }
}
