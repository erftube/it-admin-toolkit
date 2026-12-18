<#
.SYNOPSIS
    Tests DNS resolution, ping, and TCP port reachability for a list of hosts.

.DESCRIPTION
    A first-step network troubleshooting helper. For each target it checks:
      1. DNS lookup (does the name resolve, and to what IP?)
      2. ICMP ping (is the host responding?)
      3. TCP port test (is the service port open?)
    Results are shown in a table and optionally exported to CSV.

.PARAMETER Targets
    Hostnames or IPs to test.

.PARAMETER Port
    TCP port to test. Default 443.

.PARAMETER OutputPath
    Optional CSV path for the results.

.EXAMPLE
    .\Test-NetworkConnectivity.ps1 -Targets google.com,github.com -Port 443

.EXAMPLE
    .\Test-NetworkConnectivity.ps1 -Targets 192.168.1.1,fileserver01 -Port 445 -OutputPath .\net.csv
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string[]]$Targets,
    [int]$Port = 443,
    [string]$OutputPath
)

$results = foreach ($target in $Targets) {
    # DNS
    $dnsIp = $null
    try {
        $dnsIp = (Resolve-DnsName -Name $target -Type A -ErrorAction Stop |
                    Where-Object { $_.Type -eq 'A' } |
                    Select-Object -First 1).IPAddress
    }
    catch { }
    if (-not $dnsIp -and $target -as [ipaddress]) { $dnsIp = $target }

    # Ping
    $ping = Test-Connection -ComputerName $target -Count 2 -Quiet -ErrorAction SilentlyContinue

    # TCP port
    $tcp = $false
    try {
        $tcp = (Test-NetConnection -ComputerName $target -Port $Port -WarningAction SilentlyContinue).TcpTestSucceeded
    }
    catch { }

    [pscustomobject]@{
        Target      = $target
        DnsResolved = [bool]$dnsIp
        IPAddress   = $dnsIp
        PingOK      = $ping
        Port        = $Port
        PortOpen    = $tcp
    }
}

$results | Format-Table -AutoSize

if ($OutputPath) {
    $results | Export-Csv -Path $OutputPath -NoTypeInformation
    Write-Host "Results saved to $OutputPath"
}
