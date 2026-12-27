# TEST ONLY: while the local Hyper-V test VM runs, save a screenshot + status every few seconds to
# D:\ROK-VM\watch\ (shot.png, status.txt) so Claude can check boot without keyboard/mouse input.
# Needs an elevated PowerShell (Hyper-V WMI). Stops after -Minutes.
param([string]$Name = "ROK OS Test", [int]$Minutes = 20, [int]$Every = 10, [string]$Out = "D:\ROK-VM\watch")
New-Item -ItemType Directory -Force $Out | Out-Null
Start-Transcript -Path "$Out\transcript.txt" -Force | Out-Null
trap { "$(Get-Date -Format s) fatal: $_" | Add-Content "$Out\errors.txt"; continue }
Add-Type -AssemblyName System.Drawing
$ns = "root\virtualization\v2"
$end = (Get-Date).AddMinutes($Minutes)
while ((Get-Date) -lt $end) {
    try {
        $vm = Get-VM -Name $Name -ErrorAction Stop
        $ips = (Get-VMNetworkAdapter -VMName $Name).IPAddresses -join ","
        "$(Get-Date -Format s) state=$($vm.State) uptime=$($vm.Uptime) heartbeat=$($vm.Heartbeat) ips=$ips" | Set-Content "$Out\status.txt"
        # Classic WMI path (the CIM variant hangs on this Windows build).
        $cs = Get-WmiObject -Namespace $ns -Query "SELECT * FROM Msvm_ComputerSystem WHERE ElementName='$Name'"
        $vs = $cs.GetRelated("Msvm_VirtualSystemSettingData") | Where-Object { $_.VirtualSystemType -eq "Microsoft:Hyper-V:System:Realized" }
        $svc = Get-WmiObject -Namespace $ns -Class Msvm_VirtualSystemManagementService
        $w = 1280; $h = 720
        $r = $svc.GetVirtualSystemThumbnailImage($vs, $w, $h)
        if ($r.ImageData) {
            # RGB565 → bitmap
            $bmp = New-Object System.Drawing.Bitmap $w, $h, ([System.Drawing.Imaging.PixelFormat]::Format16bppRgb565)
            $rect = New-Object System.Drawing.Rectangle 0, 0, $w, $h
            $data = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::WriteOnly, $bmp.PixelFormat)
            [System.Runtime.InteropServices.Marshal]::Copy([byte[]]$r.ImageData, 0, $data.Scan0, $r.ImageData.Length)
            $bmp.UnlockBits($data)
            $bmp.Save("$Out\shot.tmp.png", [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
            Move-Item -Force "$Out\shot.tmp.png" "$Out\shot.png"
        }
    } catch { "$(Get-Date -Format s) error: $($_.Exception.Message)" | Add-Content "$Out\errors.txt" }
    Start-Sleep -Seconds $Every
}
