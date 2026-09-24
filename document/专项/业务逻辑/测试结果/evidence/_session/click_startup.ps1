Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
$sig = @"
using System;
using System.Runtime.InteropServices;
public class MouseClickerJ {
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int X, int Y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint dwFlags, uint dx, uint dy, uint dwData, UIntPtr dwExtraInfo);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
  public const uint LEFTDOWN = 0x0002;
  public const uint LEFTUP = 0x0004;
  public static void Click(int x, int y) {
    SetCursorPos(x,y);
    mouse_event(LEFTDOWN,0,0,0,UIntPtr.Zero);
    System.Threading.Thread.Sleep(40);
    mouse_event(LEFTUP,0,0,0,UIntPtr.Zero);
  }
}
"@
Add-Type -TypeDefinition $sig -ErrorAction SilentlyContinue
$hwnd = (Get-Process -Id 14500).MainWindowHandle
[MouseClickerJ]::SetForegroundWindow($hwnd)
Start-Sleep -Milliseconds 200
# probe likely control-panel buttons in left operator pane
$pts = @(
  @{n='tl';x=520;y=340},
  @{n='t2';x=620;y=340},
  @{n='t3';x=720;y=340},
  @{n='m1';x=520;y=420},
  @{n='m2';x=620;y=420},
  @{n='m3';x=720;y=420},
  @{n='b1';x=520;y=520},
  @{n='b2';x=620;y=520}
)
foreach ($p in $pts) {
  "click $($p.n) $($p.x) $($p.y)"
  [MouseClickerJ]::Click($p.x,$p.y)
  Start-Sleep -Milliseconds 350
}
Start-Sleep -Seconds 1
python 'C:\Users\Geng\Desktop\test\test\evidence\_session\grab_win2.py'
