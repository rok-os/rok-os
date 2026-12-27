# TEST ONLY: Hyper-V VM "ROK OS Encrypted" from the encrypted test disk (tools/build-test-luks-disk.sh).
# Run as Administrator:
#   powershell -ExecutionPolicy Bypass -File C:\path\to\rok-os\tools\hyperv-luks-vm.ps1
#       → creates the VM (virtual TPM on, Secure Boot off) and starts it
#   powershell -ExecutionPolicy Bypass -File C:\path\to\rok-os\tools\hyperv-luks-vm.ps1 -SecureBootOn
#       → stops the VM, turns Secure Boot on (Microsoft UEFI CA, which signs the Fedora shim), starts it
param([switch]$SecureBootOn)
$ErrorActionPreference = "Stop"
$name = "ROK OS Encrypted"
$vhdx = "C:\ROK-VM\Virtual Hard Disks\rok-os-luks.vhdx"

if ($SecureBootOn) {
    Stop-VM -Name $name -Force -ErrorAction SilentlyContinue
    # The template (Microsoft UEFI CA) was set at creation; Hyper-V refuses to change it once the vTPM is in use.
    Set-VMFirmware -VMName $name -EnableSecureBoot On
    Start-VM -Name $name
    Write-Host "Done: '$name' restarted with Secure Boot ON."
    exit 0
}

& "$PSScriptRoot\hyperv-test-vm.ps1" -Vhdx $vhdx -Name $name
Stop-VM -Name $name -TurnOff -Force
Set-VMFirmware -VMName $name -EnableSecureBoot Off
Start-VM -Name $name
Write-Host "Done: '$name' is running (virtual TPM on, Secure Boot off)."
Write-Host "Open it in Hyper-V Manager (Connect): it asks for the disk password. Type: rok-test-disk"
