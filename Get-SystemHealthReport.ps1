<#
.SYNOPSIS
    Collects a quick health snapshot of a Windows machine (local or remote) and exports it to CSV.

.DESCRIPTION
    Reports OS version, uptime, CPU load, memory usage, and free space on each fixed disk.
    Flags disks below a free-space threshold so a technician can spot problems quickly.

.PARAMETER ComputerName
    One or more computers to check. Defaults to the local machine.

.PARAMETER DiskWarningPercent
    Free-space percentage below which a disk is flagged as WARNING. Default 15.

.PARAMETER OutputPath
    Where to save the CSV report. Default: .\SystemHealth_<date>.csv

.EXAMPLE
    .\Get-SystemHealthReport.ps1

.EXAMPLE
    .\Get-SystemHealthReport.ps1 -ComputerName PC01,PC02 -DiskWarningPercent 20
#>
[CmdletBinding()]
param(
    [string[]]$ComputerName = $env:COMPUTERNAME,
    [int]$DiskWarningPercent = 15,
    [string]$OutputPath = ".\SystemHealth_$(Get-Date -Format 'yyyyMMdd_HHmm').csv"
)

$results = foreach ($computer in $ComputerName) {
    try {
        $os   = Get-CimInstance -ClassName Win32_OperatingSystem -ComputerName $computer -ErrorAction Stop
        $cpu  = (Get-CimInstance -ClassName Win32_Processor -ComputerName $computer |
                    Measure-Object -Property LoadPercentage -Average).Average
        $uptimeDays = [math]::Round(((Get-Date) - $os.LastBootUpTime).TotalDays, 1)
        $memUsedPct = [math]::Round((($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) /
                                      $os.TotalVisibleMemorySize) * 100, 1)

        $disks = Get-CimInstance -ClassName Win32_LogicalDisk -ComputerName $computer -Filter 'DriveType=3'
        foreach ($disk in $disks) {
            $freePct = [math]::Round(($disk.FreeSpace / $disk.Size) * 100, 1)
            [pscustomobject]@{
                Computer     = $computer
                OS           = $os.Caption
                UptimeDays   = $uptimeDays
                CpuLoadPct   = $cpu
                MemoryUsedPct = $memUsedPct
                Drive        = $disk.DeviceID
                DiskFreePct  = $freePct
                DiskStatus   = if ($freePct -lt $DiskWarningPercent) { 'WARNING' } else { 'OK' }
            }
        }
    }
    catch {
        Write-Warning "Could not query $computer : $($_.Exception.Message)"
    }
}

$results | Format-Table -AutoSize
$results | Export-Csv -Path $OutputPath -NoTypeInformation
Write-Host "Report saved to $OutputPath"
