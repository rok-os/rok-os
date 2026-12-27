# Creates (or recreates) the local Hyper-V test VM "ROK OS Test" from a ROK OS VHDX.
# Generation 2 = UEFI with Secure Boot (Microsoft UEFI CA template, which signs the Fedora shim).
# Needs an elevated PowerShell (Hyper-V). Test machine only; it never touches other VMs.
# Usage (as Administrator):  powershell -ExecutionPolicy Bypass -File hyperv-test-vm.ps1 -Vhdx D:\ROK-VM\rok-os.vhdx
param(
    [Parameter(Mandatory = $true)][string]$Vhdx,
    [string]$Name = "ROK OS Test",
    [int]$Cpus = 6,
    [long]$MemoryGB = 8
)
$ErrorActionPreference = "Stop"

if (-not (Test-Path $Vhdx)) { throw "VHDX not found: $Vhdx" }

$existing = Get-VM -Name $Name -ErrorAction SilentlyContinue
if ($existing) {
    if ($existing.State -ne "Off") { Stop-VM -Name $Name -TurnOff -Force }
    Remove-VM -Name $Name -Force
}

$switch = Get-VMSwitch -Name "Default Switch" -ErrorAction SilentlyContinue
if (-not $switch) { throw "Hyper-V 'Default Switch' is missing" }

New-VM -Name $Name -Generation 2 -MemoryStartupBytes ($MemoryGB * 1GB) -VHDPath $Vhdx -SwitchName "Default Switch" | Out-Null
Set-VM -Name $Name -ProcessorCount $Cpus -StaticMemory -AutomaticCheckpointsEnabled $false -CheckpointType Disabled
Set-VMFirmware -VMName $Name -EnableSecureBoot On -SecureBootTemplate "MicrosoftUEFICertificateAuthority"
try {
    Set-VMKeyProtector -VMName $Name -NewLocalKeyProtector
    Enable-VMTPM -VMName $Name
} catch { Write-Warning "Virtual TPM not enabled: $($_.Exception.Message)" }
Set-VMVideo -VMName $Name -HorizontalResolution 1920 -VerticalResolution 1080 -ResolutionType Single -ErrorAction SilentlyContinue
Enable-VMIntegrationService -VMName $Name -Name "Guest Service Interface"

Start-VM -Name $Name
Write-Host "Started '$Name'. Open it from Hyper-V Manager (Connect)."
Get-VM -Name $Name | Select-Object Name, State, CPUUsage, MemoryAssigned, Uptime | Format-List
