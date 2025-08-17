# ADHealthCheck.ps1
# Active Directory Domain Services Health Check Script

# Check if running as administrator
If (-NOT ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Warning "Please run this script as Administrator."
    Exit
}

# Import Active Directory module
Import-Module ActiveDirectory

# Get domain controllers
$DCs = Get-ADDomainController -Filter *

Write-Host "Active Directory Health Check Report" -ForegroundColor Cyan
Write-Host "====================================="

foreach ($DC in $DCs) {
    Write-Host "`nChecking Domain Controller: $($DC.HostName)" -ForegroundColor Yellow

    # Basic connectivity
    Try {
        Test-Connection -ComputerName $DC.HostName -Count 2 -ErrorAction Stop | Out-Null
        Write-Host "  Connectivity: OK" -ForegroundColor Green
    } Catch {
        Write-Host "  Connectivity: FAILED" -ForegroundColor Red
        Continue
    }

    # Replication status
    $repStatus = Get-ADReplicationPartnerMetadata -Target $DC.HostName -ErrorAction SilentlyContinue
    If ($repStatus) {
        $failed = $repStatus | Where-Object {$_.LastReplicationResult -ne 0}
        If ($failed) {
            Write-Host "  Replication: Issues Detected" -ForegroundColor Red
            $failed | ForEach-Object {
                Write-Host "    Partner: $($_.Partner) - Last Result: $($_.LastReplicationResult)"
            }
        } Else {
            Write-Host "  Replication: OK" -ForegroundColor Green
        }
    } Else {
        Write-Host "  Replication: Unable to retrieve status" -ForegroundColor Red
    }

    # DCDiag summary
    Write-Host "  Running DCDiag..." -ForegroundColor Gray
    $dcdiag = dcdiag /s:$($DC.HostName) /test:DNS /f:dcdiag_$($DC.HostName).txt
    Write-Host "  DCDiag output saved to dcdiag_$($DC.HostName).txt"
}

# Forest and domain info
$forest = Get-ADForest
$domain = Get-ADDomain

Write-Host "`nForest: $($forest.Name)"
Write-Host "Domain: $($domain.DNSRoot)"
Write-Host "Domain Functional Level: $($domain.DomainMode)"
Write-Host "Forest Functional Level: $($forest.ForestMode)"

Write-Host "`nHealth check completed."