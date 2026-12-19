function Optimize-DockerDisk {
  <#
  .SYNOPSIS
    Limpa o Docker e compacta o docker_data.vhdx, devolvendo espaço ao Windows.
  .DESCRIPTION
    1. Sobe o Docker Desktop, se necessário
    2. Remove imagens dangling e o build cache (opcional: containers parados)
    3. fstrim no ext4 interno do Docker
    4. Para o Docker Desktop e o WSL
    5. Compacta o VHDX com diskpart (uma única elevação/UAC)
    6. Opcional: sobe o Docker de novo
  .EXAMPLE
    Optimize-DockerDisk
  .EXAMPLE
    Optimize-DockerDisk -IncludeStoppedContainers -Restart
  #>
  [CmdletBinding(SupportsShouldProcess)]
  param(
    [switch]$IncludeStoppedContainers,
    [switch]$SkipPrune,
    [switch]$Restart,
    [string]$VhdPath = "$env:LOCALAPPDATA\Docker\wsl\disk\docker_data.vhdx",
    [int]$EngineTimeoutSec = 120
  )

  $dockerDesktopExe = "$env:ProgramFiles\Docker\Docker\Docker Desktop.exe"

  function Wait-DockerEngine {
    param([int]$TimeoutSec)
    $deadline = (Get-Date).AddSeconds($TimeoutSec)
    while ((Get-Date) -lt $deadline) {
      docker info --format '{{.ServerVersion}}' *> $null
      if ($LASTEXITCODE -eq 0) { return $true }
      Start-Sleep -Seconds 3
    }
    return $false
  }

  # --- Pré-checagens ---------------------------------------------------------
  if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Status -Message "Docker CLI not found in PATH." -Type "ERROR"; return
  }
  if (-not (Test-Path $VhdPath)) {
    Write-Status -Message "VHDX not found: $VhdPath" -Type "ERROR"; return
  }
  $sizeBefore = (Get-Item $VhdPath).Length
  Write-Status -Message ("VHDX before: {0:N1} GB" -f ($sizeBefore / 1GB)) -Type "INFO"

  # --- 1. Engine no ar --------------------------------------------------------
  docker info --format '{{.ServerVersion}}' *> $null
  if ($LASTEXITCODE -ne 0) {
    Write-Status -Message "Starting Docker Desktop..." -Type "INFO"
    Start-Process $dockerDesktopExe
    if (-not (Wait-DockerEngine -TimeoutSec $EngineTimeoutSec)) {
      Write-Status -Message "Docker engine did not start within $EngineTimeoutSec s." -Type "ERROR"; return
    }
  }

  # --- 2. Limpeza -------------------------------------------------------------
  if (-not $SkipPrune) {
    if ($PSCmdlet.ShouldProcess('Docker', 'Prune dangling images and build cache')) {
      docker image prune -f   | Out-Null
      docker builder prune -f | Out-Null
      if ($IncludeStoppedContainers) { docker container prune -f | Out-Null }
      Write-Status -Message "Prune done (volumes untouched)." -Type "INFO"
    }
  }

  # --- 3. fstrim --------------------------------------------------------------
  $trim = docker run --rm --privileged --pid=host alpine nsenter -t 1 -m -- fstrim -av 2>&1
  if ($LASTEXITCODE -eq 0) {
    $trim | ForEach-Object { Write-Status -Message "fstrim: $_" -Type "INFO" }
  }
  else {
    Write-Status -Message "fstrim failed; compaction will reclaim less space." -Type "WARN"
  }

  # --- 4. Parar Docker e WSL --------------------------------------------------
  if (-not $PSCmdlet.ShouldProcess($VhdPath, 'Stop Docker/WSL and compact VHDX')) { return }

  Write-Status -Message "Stopping Docker Desktop and WSL..." -Type "INFO"
  docker desktop stop *> $null
  if ($LASTEXITCODE -ne 0) { Get-Process 'Docker Desktop' -ErrorAction SilentlyContinue | Stop-Process -Force }
  wsl --shutdown
  Start-Sleep -Seconds 5

  # --- 5. Compactar (elevado) -------------------------------------------------
  $dpScript = Join-Path $env:TEMP 'docker-compact.diskpart.txt'
  @(
    "select vdisk file=`"$VhdPath`""
    'attach vdisk readonly'
    'compact vdisk'
    'detach vdisk'
  ) | Set-Content -Path $dpScript -Encoding ascii

  Write-Status -Message "Compacting VHDX (UAC prompt)... this may take a few minutes." -Type "INFO"
  try {
    $proc = Start-Process diskpart -Verb RunAs -WindowStyle Hidden -Wait -PassThru `
      -ArgumentList '/s', "`"$dpScript`""
  }
  catch {
    Write-Status -Message "UAC declined or elevation failed: $($_.Exception.Message)" -Type "ERROR"; return
  }
  finally {
    Remove-Item $dpScript -ErrorAction SilentlyContinue
  }

  if ($proc.ExitCode -ne 0) {
    Write-Status -Message "diskpart exited with code $($proc.ExitCode). Is the VHDX still in use?" -Type "ERROR"; return
  }

  $sizeAfter = (Get-Item $VhdPath).Length
  Write-Status -Message ("VHDX after: {0:N1} GB  (freed {1:N1} GB)" -f ($sizeAfter / 1GB), (($sizeBefore - $sizeAfter) / 1GB)) -Type "INFO"

  # --- 6. Reiniciar (opcional) ------------------------------------------------
  if ($Restart) {
    Write-Status -Message "Restarting Docker Desktop..." -Type "INFO"
    Start-Process $dockerDesktopExe
    if (Wait-DockerEngine -TimeoutSec $EngineTimeoutSec) {
      Write-Status -Message "Docker engine is running." -Type "INFO"
    }
    else {
      Write-Status -Message "Docker engine did not come back within $EngineTimeoutSec s." -Type "WARN"
    }
  }
}
