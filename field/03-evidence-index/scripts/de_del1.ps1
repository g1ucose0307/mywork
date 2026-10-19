$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32S {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f,uint dx,uint dy,uint d,UIntPtr e);
}
"@
[U32S]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'
function ClickXY([int]$x,[int]$y){
  [U32S]::SetCursorPos($x,$y) | Out-Null
  Start-Sleep -Milliseconds 200
  [U32S]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 60
  [U32S]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero)
  Start-Sleep -Milliseconds 300
}
function Shot([string]$name){
  $b=[System.Windows.Forms.SystemInformation]::VirtualScreen
  $bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height)
  $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
  $bmp.Save("$out\$name`_screen.png",[System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose();$bmp.Dispose()
}
$ae=[System.Windows.Automation.AutomationElement]
$p = Get-Process TestExplorer | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
$h=[IntPtr]$p.MainWindowHandle
$win=[System.Windows.Automation.AutomationElement]::FromHandle($h)
$script:log=@()
function DumpChildWindows($tag){
  $wc=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty,[System.Windows.Automation.ControlType]::Window)
  foreach($e in $win.FindAll([System.Windows.Automation.TreeScope]::Descendants,$wc)){
    try{
      $script:log += ("WIN[$tag] name=[" + $e.Current.Name + "] cls=" + $e.Current.ClassName + " rect=" + $e.Current.BoundingRectangle)
      foreach($b in $e.FindAll([System.Windows.Automation.TreeScope]::Descendants,[System.Windows.Automation.Condition]::TrueCondition)){
        try{ $script:log += ("   child: " + $b.Current.ControlType.ProgrammaticName + " name=[" + $b.Current.Name + "] rect=" + $b.Current.BoundingRectangle) }catch{}
      }
    }catch{}
  }
}
# 选择最后一行 de_dup（y=527）
ClickXY 200 527; Start-Sleep -Milliseconds 500
Shot 'del1_row_selected'
ClickXY 550 1223; Start-Sleep -Milliseconds 1500
Shot 'del1_after_delete_click'
DumpChildWindows 'del1'
$script:log | Out-File "$out\e8_log.txt" -Encoding utf8
'DEL1_DONE' | Out-File "$out\e8_done.txt" -Encoding utf8
