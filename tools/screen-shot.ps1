# TEST ONLY: save a picture of the Hyper-V console window ("<VM> on localhost - Virtual Machine
# Connection") and nothing else on the screen (only its own screen area).
param([string]$Title = "ROK OS Test on localhost - Virtual Machine Connection", [string]$Out = "D:\ROK-VM\vm.png")
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public static class W {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindow(string c, string t);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
}
"@
$proc = Get-Process vmconnect -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -like "ROK OS Test*" } | Select-Object -First 1
$h = if ($proc) { $proc.MainWindowHandle } else { [W]::FindWindow($null, $Title) }
if ($h -eq [IntPtr]::Zero) { throw "Window not found: $Title" }
$r = New-Object W+RECT
[void][W]::GetWindowRect($h, [ref]$r)
$bmp = New-Object System.Drawing.Bitmap ($r.R - $r.L), ($r.B - $r.T)
# The console runs elevated, so PrintWindow is refused; copy only its screen area, and only while it
# is the foreground window (so nothing else on the desktop ends up in the picture).
if ([W]::GetForegroundWindow() -ne $h) { $bmp.Dispose(); throw "VM window is not in front; not capturing" }
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($r.L, $r.T, 0, 0, $bmp.Size)
$bmp.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose()
"saved $Out"
