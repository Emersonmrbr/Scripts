# Profile functions live in D:\Repos\scripts\src\windows\Profile (one file per function).
$ProfileFunctionsPath = 'D:\Repos\scripts\src\windows\Profile'
. (Join-Path $ProfileFunctionsPath 'Write-Status.ps1')
. (Join-Path $ProfileFunctionsPath 'Help.ps1')
. (Join-Path $ProfileFunctionsPath 'upall.ps1')
. (Join-Path $ProfileFunctionsPath 'vmohdd.ps1')
. (Join-Path $ProfileFunctionsPath 'vmc.ps1')
. (Join-Path $ProfileFunctionsPath 'vmst.ps1')
. (Join-Path $ProfileFunctionsPath 'vmsp.ps1')
. (Join-Path $ProfileFunctionsPath 'vmca.ps1')
. (Join-Path $ProfileFunctionsPath 'clear-PC.ps1')
. (Join-Path $ProfileFunctionsPath 'Home.ps1')
. (Join-Path $ProfileFunctionsPath 'Industry.ps1')
. (Join-Path $ProfileFunctionsPath 'Start-RemoteApp.ps1')
. (Join-Path $ProfileFunctionsPath 'Stop-RemoteApp.ps1')
. (Join-Path $ProfileFunctionsPath 'Optimize-DockerDisk.ps1')
. (Join-Path $ProfileFunctionsPath 'rustdesk-server.ps1')

# Check if GitHub is reachable and fetch available Oh My Posh themes
if (Test-Connection "api.github.com" -Count 1 -Quiet) {
  # Fetch the list of available Oh My Posh themes from GitHub
  $url = "https://api.github.com/repos/JanDeDobbeleer/oh-my-posh/contents/themes"
  # Set the User-Agent header to avoid GitHub API rate limiting
  $themes = Invoke-RestMethod -Uri $url
  # Extract the theme file names from the GitHub response
  $themeFiles = $themes | Where-Object { $_.name -like "*.omp.json" } | Select-Object -ExpandProperty download_url
}
Else {
  # Initialize a random Oh My Posh theme for the PowerShell session
  $themeFiles = Get-ChildItem -Path "$env:USERPROFILE\.config\oh-my-posh" | Select-Object -ExpandProperty FullName
}
# Get a random index for the available Oh My Posh themes
$randomThemeIndex = Get-Random -Minimum 0 -Maximum $themeFiles.Count
# Initialize Oh My Posh with the randomly selected theme
oh-my-posh init pwsh --config $themeFiles[$randomThemeIndex] | Invoke-Expression

if ($LASTEXITCODE -ne 0) {
  Write-Status "Error initializing Oh My Posh: $LASTEXITCODE" -Type "ERROR"
}
Else {
  Write-Status "Oh My Posh initialized successfully." -Type "OK"
}

#f45873b3-b655-43a6-b217-97c00aa0db58 PowerToys CommandNotFound module

Import-Module -Name Microsoft.WinGet.CommandNotFound
#f45873b3-b655-43a6-b217-97c00aa0db58

# LiteLLM gateway terminal helpers (ask, claude-cheap) — versioned in the Docker
# repo; see D:\Repos\Docker\CLAUDE.md "LiteLLM" → "Terminal helpers".
if (Test-Path 'D:\Repos\AURA\clients\aura.profile.ps1') { . 'D:\Repos\AURA\clients\aura.profile.ps1' }

$handler = {
  param([string]$Line)
  if ($Line -match '(?i)password|secret|token|apikey|ConvertTo-SecureString') { return $false }
  return $true
}
Set-PSReadLineOption -AddToHistoryHandler $handler
