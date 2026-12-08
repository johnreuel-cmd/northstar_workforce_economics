$tmdlPath   = Join-Path $projectDir hiring_and_retention_triage.SemanticModeldefinitiontablesMeasuresTable.tmdl
$reportDir  = Join-Path $projectDir hiring_and_retention_triage.Reportdefinition

# 1. Get fields currently used in report JSONs
$usedInReport = Get-ChildItem -Path $reportDir -Recurse -Include visual.json,page.json,report.json 
    ForEach-Object { [regex]Matches((Get-Content $_.FullName -Raw), 'Propertyss([^]+)') } 
    ForEach-Object { $_.Groups[1].Value } 
    Sort-Object -Unique

# 2. Parse measures and their DAX expressions
$tmdl = Get-Content $tmdlPath -Raw
$measureBlocks = [regex]Matches($tmdl, (ms)^tmeasures+('([^']+)'([^s=]+))s=(.)(=^t(measurecolumnpartitionannotation)bz))
$measures = @{}
foreach ($m in $measureBlocks) {
    $name = if ($m.Groups[1].Value) { $m.Groups[1].Value } else { $m.Groups[2].Value }
    $measures[$name] = $m.Groups[3].Value
}

# 3. Trace DAX dependencies starting from report-used measures
$active = New-Object System.Collections.Generic.HashSet[string]
$queue  = New-Object System.Collections.Generic.Queue[string]

foreach ($u in $usedInReport) {
    if ($measures.ContainsKey($u) -and $active.Add($u)) { $queue.Enqueue($u) }
}

while ($queue.Count -gt 0) {
    $curr = $queue.Dequeue()
    $refs = [regex]Matches($measures[$curr], '[([^]]+)]')  ForEach-Object { $_.Groups[1].Value }
    foreach ($r in $refs) {
        if ($measures.ContainsKey($r) -and $active.Add($r)) { $queue.Enqueue($r) }
    }
}

$unused = @($measures.Keys  Where-Object { -not $active.Contains($_) }  Sort-Object)

if ($unused.Count -eq 0) {
    Write-Host 0 unused measures found. All $($measures.Count) measures are active. -ForegroundColor Green
} else {
    Write-Host Found $($unused.Count) unused measure(s) -ForegroundColor Yellow
    $unused  ForEach-Object { Write-Host  - $_ }

    $confirm = Read-Host `nDelete these $($unused.Count) unused measure(s) from MeasuresTable.tmdl (YN)
    if ($confirm -match ^[Yy]$) {
        $backupPath = $tmdlPath.bak_$(Get-Date -Format 'yyyyMMdd_HHmmss')
        Copy-Item $tmdlPath $backupPath -Force
        Write-Host Backup saved $backupPath -ForegroundColor Cyan

        $lines = [System.IO.File]ReadAllLines($tmdlPath)
        $outLines = New-Object System.Collections.Generic.List[string]
        $skip = $false
        $deletedCount = 0

        foreach ($line in $lines) {
            if ($line -match ^tmeasures+('([^']+)'([^s=]+))s=) {
                $name = if ($Matches[1]) { $Matches[1] } else { $Matches[2] }
                if ($unused -contains $name) {
                    $skip = $true
                    $deletedCount++
                    continue
                }
                $skip = $false
            } elseif ($line -match ^tS) {
                $skip = $false
            }

            if (-not $skip) { $outLines.Add($line) }
        }

        $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]WriteAllLines($tmdlPath, $outLines, $utf8NoBom)
        Write-Host Deleted $deletedCount unused measure(s). Reopen hiring_and_retention_triage.pbip to verify. -ForegroundColor Green
    } else {
        Write-Host Cancelled. No changes were made. -ForegroundColor Gray
    }
}