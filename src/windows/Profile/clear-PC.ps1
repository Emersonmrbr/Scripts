function clear-PC {
  <#
    .SYNOPSIS
    Clears temporary files on the local machine, including $env:TEMP and C:\Windows\Temp.
    .EXAMPLE
    Clear-PC # Clears temporary files on the local machine
    #>
  & "D:\Repos\scripts\src\windows\Clean-PC.ps1"

}
