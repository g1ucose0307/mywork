$ErrorActionPreference='Continue'
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32J {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr h,int x,int y,int w,int ht,bool repaint);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  public struct RECT { public int L, T, R, B; }
}
"@
[U32J]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
$p = Get-Process TestExplorer | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
$h=[IntPtr]$p.MainWindowHandle
[U32J]::ShowWindow($h,9) | Out-Null   # SW_RESTORE
Start-Sleep -Milliseconds 800
[U32J]::MoveWindow($h,0,0,2020,1290,$true) | Out-Null
Start-Sleep -Milliseconds 1000
$r=New-Object U32J+RECT
[U32J]::GetWindowRect($h,[ref]$r) | Out-Null
('rect={0},{1},{2},{3} (w={4} h={5})' -f $r.L,$r.T,$r.R,$r.B,($r.R-$r.L),($r.B-$r.T)) | Out-File "$out\fit2_rect.txt" -Encoding utf8
