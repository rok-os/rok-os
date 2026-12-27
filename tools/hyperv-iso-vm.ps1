# Creates the Hyper-V VM "ROK OS ISO" that installs ROK OS from an ISO onto a new empty 96 GB disk.
# It never touches other VMs. Run as Administrator:
#   powershell -ExecutionPolicy Bypass -File C:\path\to\rok-os\tools\hyperv-iso-vm.ps1
#   -Iso    which ISO (default: rok-os-TEST.iso = automatic test install, no clicks)
#   -SecureBoot  On to test the real Secure Boot path (the PC asks to confirm the key once: blue screen)
#   -AllowClaude adds this Windows user to "Hyper-V Administrators", so Claude can start/stop test VMs
#                without asking again (takes effect after signing out of Windows and back in)
param(
    [string]$Iso = "C:\path\to\rok-os\output\rok-os-TEST.iso",
    [string]$Name = "ROK OS ISO",
    [ValidateSet("On", "Off")][string]$SecureBoot = "Off",
    [switch]$AllowClaude
)
$ErrorActionPreference = "Stop"
if (-not (Test-Path $Iso)) { throw "ISO not found: $Iso" }
$dir = "C:\ROK-VM\$Name"
$disk = "$dir\disk.vhdx"

$existing = Get-VM -Name $Name -ErrorAction SilentlyContinue
if ($existing) {
    if ($existing.State -ne "Off") { Stop-VM -Name $Name -TurnOff -Force }
    Remove-VM -Name $Name -Force
}
New-Item -ItemType Directory -Force $dir | Out-Null
if (Test-Path $disk) { Remove-Item $disk -Force }
New-VHD -Path $disk -SizeBytes 96GB -Dynamic | Out-Null

New-VM -Name $Name -Generation 2 -MemoryStartupBytes 12GB -VHDPath $disk -SwitchName "Default Switch" | Out-Null
Set-VM -Name $Name -ProcessorCount 6 -StaticMemory -AutomaticCheckpointsEnabled $false -CheckpointType Disabled
# Nested virtualisation: the Windows Environment (a Windows VM inside ROK OS) needs /dev/kvm.
Set-VMProcessor -VMName $Name -ExposeVirtualizationExtensions $true
$dvd = Add-VMDvdDrive -VMName $Name -Path $Iso -Passthru
$hdd = Get-VMHardDiskDrive -VMName $Name
# Disk first: empty at the start, so the ISO boots; after the install the PC starts ROK OS.
Set-VMFirmware -VMName $Name -FirstBootDevice $hdd
Set-VMFirmware -VMName $Name -EnableSecureBoot $SecureBoot -SecureBootTemplate "MicrosoftUEFICertificateAuthority"
try { Set-VMKeyProtector -VMName $Name -NewLocalKeyProtector; Enable-VMTPM -VMName $Name } catch { Write-Warning "No virtual TPM: $($_.Exception.Message)" }
Set-VMVideo -VMName $Name -HorizontalResolution 1920 -VerticalResolution 1080 -ResolutionType Single -ErrorAction SilentlyContinue
Enable-VMIntegrationService -VMName $Name -Name "Guest Service Interface"

if ($AllowClaude) {
    $me = "$env:USERDOMAIN\$env:USERNAME"
    try { Add-LocalGroupMember -SID "S-1-5-32-578" -Member $me; Write-Host "Added $me to Hyper-V Administrators (sign out and in once)." }
    catch { Write-Host "Already in Hyper-V Administrators or not possible: $($_.Exception.Message)" }
}

Start-VM -Name $Name
Write-Host "Started '$Name' from $Iso (Secure Boot $SecureBoot). Open it from Hyper-V Manager > Connect."
