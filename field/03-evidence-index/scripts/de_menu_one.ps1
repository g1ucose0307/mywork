param([string]$Name='menu',[int]$X=164)
$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices; using System.Text;
public class Win12 {
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc cb, IntPtr l);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
  public static int CountWindows(uint pid){
    int n=0;
    EnumWindows((h,l)=>{ uint p; GetWindowThreadProcessId(h,out p); if(p==pid) n++; return true; }, IntPtr.Zero);
    return n;
  }
}
"@
[Win12]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
$p = Get-Process TestExplorer | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
$pid32=[uint32]$p.Id
function ClickXY([int]$x,[int]$y){
  [Win12]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 150
  [Win12]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 50
  [Win12]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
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
$c0=[Win12]::CountWindows($pid32)
$opened=$false; $tries=0
for($try=0; $try -lt 4 -and -not $opened; $try++){
  $tries=$try+1
  ClickXY 700 15
  ClickXY $X 47
  Start-Sleep -Milliseconds 600
  $c1=[Win12]::CountWindows($pid32)
  if($c1 -gt $c0){ $opened=$true }
}
Shot $Name
("opened={0} tries={1} win0={2} win1={3}" -f $opened,$tries,$c0,$c1) | Out-File "$out\$Name`_log.txt" -Encoding utf8
[System.Windows.Forms.SendKeys]::SendWait('{ESC}')
