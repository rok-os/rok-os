# TEST ONLY: creates the Hyper-V VM "ROK OS Btrfs" from the btrfs test disk (tools/build-test-disk.sh).
# Secure Boot off: a disk built this way has no Universal Blue MOK key enrolled.
# Run as Administrator:  powershell -ExecutionPolicy Bypass -File C:\path\to\rok-os\tools\hyperv-btrfs-vm.ps1
$ErrorActionPreference = "Stop"
$name = "ROK OS Btrfs"
& "$PSScriptRoot\hyperv-test-vm.ps1" -Vhdx "C:\ROK-VM\Virtual Hard Disks\rok-os-btrfs.vhdx" -Name $name
Stop-VM -Name $name -TurnOff -Force
Set-VMFirmware -VMName $name -EnableSecureBoot Off
Start-VM -Name $name
Write-Host "Done: '$name' is running with Secure Boot off."
