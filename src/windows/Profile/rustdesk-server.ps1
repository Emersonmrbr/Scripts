function rustdesk-server {
  <#
    Turns the RustDesk server on Azure (Brazil South, subscription nucleomap-web) on or off.
    Usage:  rustdesk-server on | off | status
    Clients use the fixed name rustdesk-b6ac3d.brazilsouth.cloudapp.azure.com
    "off" deallocates the VM and deletes the public IP (billed even while stopped),
          then shows the session's running time and estimated cost.
    "on" recreates the IP with the same DNS label and starts the VM.
    "status" shows state, month-to-date actual cost (Cost Management, lags ~8-24h)
          and total running time this month (from the activity log).
    Runbook rustdesk-off (account rustdesk-auto) shuts it down every 4h (00, 04, 08, 12, 16, 20).
  #>
  param([Parameter(Mandatory)][ValidateSet('on','off','status')][string]$Action)
  $ErrorActionPreference = 'Stop'
  $rg='rustdesk-rg'; $vm='rustdesk'; $nic='rustdeskVMNic'; $ipc='ipconfigrustdesk'
  $ip='rustdesk-ip'; $dns='rustdesk-b6ac3d'
  $fqdn="$dns.brazilsouth.cloudapp.azure.com"
  # Estimated hourly rates (BRL) while running: VM Standard_D2als_v7 + Standard public IP
  $vmRate = 0.76; $ipRate = 0.03; $hourRate = $vmRate + $ipRate
  $br = [Globalization.CultureInfo]'pt-BR'
  az account set -s nucleomap-web

  function Format-Span([TimeSpan]$t) { '{0}h {1:00}m' -f [int][Math]::Floor($t.TotalHours), $t.Minutes }
  function Format-Brl([double]$v) { $v.ToString('C2', $br) }

  # Running intervals of the VM since $since (UTC), from start/deallocate events in the activity log (90-day retention)
  function Get-RunIntervals([datetime]$since) {
    $id = az vm show -g $rg -n $vm --query id -o tsv
    $days = [Math]::Min(89, [Math]::Ceiling(([datetime]::UtcNow - $since).TotalDays) + 1)
    $ev = az monitor activity-log list --resource-id $id --offset "${days}d" `
          --query "[?status.value=='Succeeded'].{t:eventTimestamp,op:operationName.value}" -o json | ConvertFrom-Json
    $ev = $ev | Where-Object { $_.op -match '/(start|deallocate|powerOff)/action$' } |
          ForEach-Object { [pscustomobject]@{ t = ([datetimeoffset]$_.t).UtcDateTime; on = $_.op -match '/start/' } } |
          Sort-Object t
    $list = @(); $start = $null
    foreach ($e in $ev) {
      if ($e.on) { if (-not $start) { $start = $e.t } }
      elseif ($start) { $list += [pscustomobject]@{ Start = $start; End = $e.t }; $start = $null }
    }
    if ($start) { $list += [pscustomobject]@{ Start = $start; End = $null } }   # still running
    $list | Where-Object { -not $_.End -or $_.End -gt $since }
  }

  function Get-MonthToDateCost {
    $sub = az account show --query id -o tsv
    $f = New-TemporaryFile
    Set-Content $f '{"type":"ActualCost","timeframe":"MonthToDate","dataset":{"granularity":"None","aggregation":{"c":{"name":"Cost","function":"Sum"}}}}'
    try {
      # az failing (e.g. 429 throttling) does not throw: check $LASTEXITCODE, retry a few times, else return $null
      foreach ($try in 1..3) {
        $out = az rest --method post --body "@$f" `
          --url "https://management.azure.com/subscriptions/$sub/resourceGroups/$rg/providers/Microsoft.CostManagement/query?api-version=2023-11-01" `
          --query "properties.rows" -o json 2>$null
        if ($LASTEXITCODE -eq 0) {
          $rows = $out | ConvertFrom-Json
          return $(if ($rows) { [double]$rows[0][0] } else { 0.0 })
        }
        if ($try -lt 3) { Start-Sleep -Seconds (5 * $try) }
      }
      $null
    } catch { $null } finally { Remove-Item $f -ErrorAction SilentlyContinue }
  }

  # Automation job runtime this month (free tier: 500 min/month), from the jobs API of account rustdesk-auto
  function Get-AutomationMinutes([datetime]$since) {
    $sub = az account show --query id -o tsv
    # No $filter in the URL: '&' breaks az.cmd on Windows, so filter by date below
    $url = "https://management.azure.com/subscriptions/$sub/resourceGroups/$rg/providers/Microsoft.Automation/automationAccounts/rustdesk-auto/jobs?api-version=2023-11-01"
    $jobs = @()
    try {
      while ($url) {
        $out = az rest --method get --url $url -o json 2>$null
        if ($LASTEXITCODE -ne 0) { return $null }
        $page = $out | ConvertFrom-Json
        $jobs += $page.value; $url = $page.nextLink
      }
    } catch { return $null }
    $jobs = @($jobs | Where-Object { $_.properties.startTime -and ([datetimeoffset]$_.properties.startTime).UtcDateTime -ge $since })
    $sec = 0.0; $billed = 0; $failed = 0
    foreach ($j in $jobs) {
      $p = $j.properties
      if (-not $p.startTime) { continue }
      $end = if ($p.endTime) { ([datetimeoffset]$p.endTime).UtcDateTime } else { [datetime]::UtcNow }
      $s = ($end - ([datetimeoffset]$p.startTime).UtcDateTime).TotalSeconds
      $sec += $s; $billed += [Math]::Ceiling($s / 60)
      if ($p.status -eq 'Failed') { $failed++ }
    }
    [pscustomobject]@{ Jobs = $jobs.Count; Minutes = $sec / 60; Billed = $billed; Failed = $failed }
  }

  switch ($Action) {
    'on' {
      if (-not (az network public-ip show -g $rg -n $ip --query id -o tsv 2>$null)) {
        az network public-ip create -g $rg -n $ip -l brazilsouth --sku Standard --dns-name $dns -o none
        az network nic ip-config update -g $rg --nic-name $nic -n $ipc --public-ip-address $ip -o none
      }
      az vm start -g $rg -n $vm -o none
      $addr = az network public-ip show -g $rg -n $ip --query ipAddress -o tsv
      Write-Host "Server ON: $fqdn ($addr). Auto shutdown every 4h (00, 04, 08, 12, 16, 20)."
    }
    'off' {
      $power = az vm get-instance-view -g $rg -n $vm --query "instanceView.statuses[?starts_with(code,'PowerState/')].code | [0]" -o tsv
      az vm deallocate -g $rg -n $vm -o none
      if (az network public-ip show -g $rg -n $ip --query id -o tsv 2>$null) {
        az network nic ip-config update -g $rg --nic-name $nic -n $ipc --remove publicIpAddress -o none
        az network public-ip delete -g $rg -n $ip -o none
      }
      Write-Host "Server OFF (VM deallocated, public IP removed)."
      if ($power -ne 'PowerState/deallocated') {
        $last = Get-RunIntervals ([datetime]::UtcNow.AddDays(-7)) | Select-Object -Last 1
        if ($last) {
          $end = if ($last.End) { $last.End } else { [datetime]::UtcNow }
          $dur = $end - $last.Start
          Write-Host ("Session: {0} (started {1:dd/MM HH:mm}) - estimated cost {2}" -f `
            (Format-Span $dur), $last.Start.ToLocalTime(), (Format-Brl ($dur.TotalHours * $hourRate)))
        }
      } else { Write-Host "It was already off - no session to report." }
    }
    'status' {
      $power = az vm get-instance-view -g $rg -n $vm --query "instanceView.statuses[?starts_with(code,'PowerState/')].displayStatus | [0]" -o tsv
      Write-Host "VM: $power"
      $info = az network public-ip show -g $rg -n $ip --query "[ipAddress,dnsSettings.fqdn]" -o tsv 2>$null
      if ($info) { Write-Host "Public IP: $($info -join ' / ')" } else { Write-Host 'No public IP (server off)' }

      $now = [datetime]::UtcNow
      $monthStart = [datetime]::new($now.Year, $now.Month, 1, 0, 0, 0, [DateTimeKind]::Utc)
      $total = [TimeSpan]::Zero; $running = $null
      foreach ($i in Get-RunIntervals $monthStart) {
        $s = if ($i.Start -lt $monthStart) { $monthStart } else { $i.Start }
        $e = if ($i.End) { $i.End } else { $running = $now - $i.Start; $now }
        $total += $e - $s
      }
      if ($running) { Write-Host ("Current session: {0} - estimated {1}" -f (Format-Span $running), (Format-Brl ($running.TotalHours * $hourRate))) }
      Write-Host ("Running time this month: {0} - estimated {1} (at {2}/h)" -f `
        (Format-Span $total), (Format-Brl ($total.TotalHours * $hourRate)), (Format-Brl $hourRate))
      $cost = Get-MonthToDateCost
      if ($null -ne $cost) { Write-Host ("Actual cost this month (Azure, delayed ~8-24h, incl. disk): {0}" -f (Format-Brl $cost)) }
      else { Write-Host "Actual cost: unavailable (Cost Management query failed)" }
      $auto = Get-AutomationMinutes $monthStart
      if ($auto) {
        Write-Host ("Automation this month: {0} jobs ({1} failed), {2:N1} min runtime, ~{3} min rounded per job - free tier 500 min ({4:P0} used)" -f `
          $auto.Jobs, $auto.Failed, $auto.Minutes, $auto.Billed, ($auto.Billed / 500))
      } else { Write-Host "Automation minutes: unavailable (jobs query failed)" }
    }
  }
}
