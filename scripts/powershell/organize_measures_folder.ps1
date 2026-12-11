$tmdlPath = "[path_to]\MeasuresTable.tmdl"

# 1. Backup MeasuresTable.tmdl
$backupPath = "$tmdlPath.bak_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
Copy-Item $tmdlPath $backupPath -Force
Write-Host "Backup saved: $backupPath" -ForegroundColor Cyan

# 2. Subfolder map for all 82 measures
$folderMap = @{
    # Executive
    "Total Exposure"                                  = "Executive\KPIs"
    "Total Exposure Impact"                           = "Executive\KPIs"
    "Total Exposure YoY %"                            = "Executive\KPIs"
    "Prior-Year Monthly Exposure Avg"                 = "Executive\KPIs"
    "Role Cumulative Exposure %"                      = "Executive\KPIs"
    "Roles to 50% Exposure"                           = "Executive\KPIs"
    "Total Exposure (Subtext)"                        = "Executive\Subtext & Titles"
    "Summary Seats Short (Subtext)"                   = "Executive\Subtext & Titles"
    "Role Pareto (Title)"                             = "Executive\Subtext & Titles"
    "Header Metadata Strip"                           = "Executive\Subtext & Titles"

    # Hiring
    "Active Requisitions"                             = "Hiring\KPIs"
    "Approved Plan Headcount"                         = "Hiring\KPIs"
    "Seats Short"                                     = "Hiring\KPIs"
    "Seats Short %"                                   = "Hiring\KPIs"
    "Uncovered Seats"                                 = "Hiring\KPIs"
    "Open Reqs Past SLA %"                            = "Hiring\KPIs"
    "Vacancy Cash Cost"                               = "Hiring\KPIs"
    "Vacancy Cash Cost (Financial)"                   = "Hiring\KPIs"
    "Watchlist Escalated Flag"                        = "Hiring\KPIs"
    "Seats Short (Subtext)"                           = "Hiring\Subtext"
    "Uncovered Seats (Subtext)"                       = "Hiring\Subtext"
    "Open Reqs Past SLA % (Subtext)"                  = "Hiring\Subtext"
    "Vacancy Cash Cost (Subtext)"                     = "Hiring\Subtext"
    "Escalated Seats (Subtext)"                       = "Hiring\Subtext"

    # Retention
    "Average Active Headcount"                        = "Retention\KPIs"
    "Regrettable Exits"                               = "Retention\KPIs"
    "Regrettable Rate"                                = "Retention\KPIs"
    "Regrettable Rate (Trailing 12M)"                 = "Retention\KPIs"
    "Regrettable Rate (Trailing 12M Prior Year)"      = "Retention\KPIs"
    "Weighted Target Rate"                            = "Retention\KPIs"
    "Weighted Target Rate (Period Line)"              = "Retention\KPIs"
    "Regrettable Gap (pp)"                            = "Retention\KPIs"
    "Early-Tenure Exit Share"                         = "Retention\KPIs"
    "Retention Exposure"                              = "Retention\KPIs"
    "Retention Exposure (Cash)"                       = "Retention\KPIs"
    "Retention Exposure (Ramp-Up)"                    = "Retention\KPIs"
    "Retention Exposure (Financial)"                  = "Retention\KPIs"
    "Replacement Cost per Exit"                       = "Retention\KPIs"
    "Exit Reason Replacement Cost (12M Regrettable)"  = "Retention\KPIs"
    "Retention Bullet Gap"                            = "Retention\KPIs"
    "Regrettable Exits (Subtext)"                     = "Retention\Subtext"
    "Regrettable Rate (Subtext)"                      = "Retention\Subtext"
    "Early-Tenure Exit Share (Subtext)"               = "Retention\Subtext"
    "Retention Exposure (Subtext)"                    = "Retention\Subtext"
    "Replacement Cost per Exit (Subtext)"             = "Retention\Subtext"
    "Exit Reason Chart Title"                         = "Retention\Subtext"
    "Exit Reason Label Detail"                        = "Retention\Subtext"

    # Triage & Actions
    "Verdict"                                         = "Triage & Actions\Signals"
    "Hiring Signal"                                   = "Triage & Actions\Signals"
    "Retention Signal"                                = "Triage & Actions\Signals"
    "Site Tag"                                        = "Triage & Actions\Signals"
    "Cohort Lead Lever"                               = "Triage & Actions\Signals"
    "Department Priority Action"                      = "Triage & Actions\Recommendations"
    "Role Recommended Action"                         = "Triage & Actions\Recommendations"
    "Site Hotspot Recommended Action"                 = "Triage & Actions\Recommendations"
    "Cohort Dept x Site"                              = "Triage & Actions\Recommendations"
    "Cohort Role x Site"                              = "Triage & Actions\Recommendations"

    # Display & Formatting
    "Verdict Pill SVG"                                = "Display & Formatting\SVG Pills"
    "Cohort Lead Lever Pill SVG"                      = "Display & Formatting\SVG Pills"
    "Rule Verdict Pill SVG"                           = "Display & Formatting\SVG Pills"
    "Definition Domain Pill SVG"                      = "Display & Formatting\SVG Pills"
    "Retention Bullet SVG"                            = "Display & Formatting\SVG Pills"
    "Heatmap Matrix Cell (Display)"                   = "Display & Formatting\Table & Matrix"
    "Heatmap Background Color"                        = "Display & Formatting\Table & Matrix"
    "Heatmap Font Color"                              = "Display & Formatting\Table & Matrix"
    "Regrettable Rate vs Target (Display)"            = "Display & Formatting\Table & Matrix"
    "Regrettable Rate vs Target (Font Color)"         = "Display & Formatting\Table & Matrix"
    "Regrettable Exits (Display)"                     = "Display & Formatting\Table & Matrix"
    "Open Reqs Past SLA % (Display)"                  = "Display & Formatting\Table & Matrix"
    "Seats Short (Display)"                           = "Display & Formatting\Table & Matrix"
    "Past SLA (Display)"                              = "Display & Formatting\Table & Matrix"
    "Retention Bullet Gap Color"                      = "Display & Formatting\Table & Matrix"

    # Helpers
    "Cohort Share Trigger"                            = "Helpers\Thresholds"
    "Past SLA Min Reqs Threshold"                     = "Helpers\Thresholds"
    "Past SLA Trigger"                                = "Helpers\Thresholds"
    "Privacy Min Avg HC"                              = "Helpers\Thresholds"
    "Privacy Min Exit Count"                          = "Helpers\Thresholds"
    "Regrettable Gap Trigger"                         = "Helpers\Thresholds"
    "Regrettable Min Exits"                           = "Helpers\Thresholds"
    "Seat Short Trigger"                              = "Helpers\Thresholds"
    "Latest Closed Friday Key"                        = "Helpers\Dates"
    "Latest Closed Month-End Key"                     = "Helpers\Dates"
}

# 3. Update existing displayFolder lines or insert before lineageTag if missing
$lines = [System.IO.File]::ReadAllLines($tmdlPath)
$outLines = New-Object System.Collections.Generic.List[string]
$currentMeasure = $null
$hasDisplayFolder = $false
$updatedCount = 0

foreach ($line in $lines) {
    if ($line -match "^\tmeasure\s+(?:'([^']+)'|([^\s=]+))\s*=") {
        $currentMeasure = if ($Matches[1]) { $Matches[1] } else { $Matches[2] }
        $hasDisplayFolder = $false
    } elseif ($line -match "^\t\S") {
        $currentMeasure = $null
        $hasDisplayFolder = $false
    }

    if ($currentMeasure -and $folderMap.ContainsKey($currentMeasure)) {
        if ($line -match "^\t\tdisplayFolder:\s*") {
            $line = "`t`tdisplayFolder: $($folderMap[$currentMeasure])"
            $hasDisplayFolder = $true
            $updatedCount++
        } elseif (-not $hasDisplayFolder -and $line -match "^\t\tlineageTag:\s*") {
            $outLines.Add("`t`tdisplayFolder: $($folderMap[$currentMeasure])")
            $hasDisplayFolder = $true
            $updatedCount++
        }
    }

    $outLines.Add($line)
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllLines($tmdlPath, $outLines, $utf8NoBom)

Write-Host "Done! Placed $updatedCount / $($folderMap.Count) measures into subfolders." -ForegroundColor Green