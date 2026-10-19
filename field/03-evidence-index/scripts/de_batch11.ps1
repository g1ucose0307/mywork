$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices; using System.Text;
public class Win11 {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
  public static int CountMenuPopups(uint pid){
    int n=0;
    EnumWindows((h,l)=>{ uint p; GetWindowThreadProcessId(h,out p); if(p==pid){ var sb=new StringBuilder(64); GetClassName(h,sb,64); if(sb.ToString()=="#32768") n++; } return true; }, IntPtr.Zero);
    return n;
  }
}
"@
[Win11]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
$p = Get-Process TestExplorer | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
$pid32=[uint32]$p.Id
function ClickXY([int]$x,[int]$y){
  [Win11]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 150
  [Win11]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 50
  [Win11]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 250
}
function Shot([string]$name){
  $b=[System.Windows.Forms.SystemInformation]::VirtualScreen
  $bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height)
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
  $bmp.Save("$out\$name`_screen.png",[System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose();$bmp.Dispose()
}
$log=@()
$menus=@(@('b11_uiv102_menu-component',65),@('b11_uiv102_menu-view',123),@('b11_uiv102_menu-tools',164),@('b11_uiv102_menu-window',217),@('b11_uiv102_menu-network',281),@('b11_uiv102_menu-help',332))
foreach($m in $menus){
  $opened=$false
  for($try=0; $try -lt 4 -and -not $opened; $try++){
    ClickXY 700 15
    ClickXY $m[1] 47
    Start-Sleep -Milliseconds 600
    if([Win11]::CountMenuPopups($pid32) -gt 0){ $opened=$true }
  }
  Shot $m[0]
  $log += ('{0}: opened={1} tries={2}' -f $m[0],$opened,($try+1))
  [System.Windows.Forms.SendKeys]::SendWait('{ESC}')
  Start-Sleep -Milliseconds 500
}
$log | Out-File "$out\b11_log.txt" -Encoding utf8
'BATCH11_DONE' | Out-File "$out\b11_done.txt" -Encoding utf8
