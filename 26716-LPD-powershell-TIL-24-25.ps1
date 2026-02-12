<#
IPBEJA _ MESI _ ESTIG
LPD PowerShell
26716 - 
#>
$isAdmin = Test-IsElevated
if ($isAdmin) {
Write-Host “Process is running with administrator privileges”
} else {
Write-Host “Process is NOT running with administrator privileges”
}