$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices; using System.Text;
public class WinUtil5 {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
  public static int CloseMatching(uint pid, string match){
    int n=0;
    EnumWindows((h,l)=>{ uint p; GetWindowThreadProcessId(h, out p); if(p==pid){ var sb=new StringBuilder(300); GetWindowText(h,sb,300); if(sb.ToString().Contains(match)){ PostMessage(h,0x0010,IntPtr.Zero,IntPtr.Zero); n++; } } return true; }, IntPtr.Zero);
    return n;
  }
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[WinUtil5]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
$p = Get-Process TestExplorer | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
$closed=[WinUtil5]::CloseMatching([uint32]$p.Id,'GLOBAL ALERT')
("closed_alerts=" + $closed) | Out-File "$out\b5_alerts.txt" -Encoding utf8
Start-Sleep -Milliseconds 1200
function ClickXY([int]$x,[int]$y){
  [WinUtil5]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 200
  [WinUtil5]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [WinUtil5]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 350
}
function Shot([string]$name){
  $b=[System.Windows.Forms.SystemInformation]::VirtualScreen
  $bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height)
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
  $bmp.Save("$out\$name`_screen.png",[System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose();$bmp.Dispose()
}
Shot 'b5_clean_state'
$menus=@(@('b5_uiv102_menu-component',65),@('b5_uiv102_menu-view',123),@('b5_uiv102_menu-tools',164),@('b5_uiv102_menu-window',217),@('b5_uiv102_menu-network',281),@('b5_uiv102_menu-help',332))
foreach($m in $menus){
  ClickXY 400 150
  ClickXY $m[1] 40
  Start-Sleep -Milliseconds 700
  Shot $m[0]
  [System.Windows.Forms.SendKeys]::SendWait('{ESC}')
  Start-Sleep -Milliseconds 400
}
'BATCH5_DONE' | Out-File "$out\b5_done.txt" -Encoding utf8
