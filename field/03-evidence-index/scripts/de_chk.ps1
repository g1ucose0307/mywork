$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32CK {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
}
"@
[U32CK]::SetProcessDPIAware() | Out-Null
$log='C:\DE_ui\out\chk_log.txt'
$lines=@()
$lines += ('TestExplorer 进程: ' + ((Get-Process TestExplorer -ErrorAction SilentlyContinue | ForEach-Object { $_.Id.ToString() + '/' + $_.MainWindowTitle }) -join ' ; '))
$ae=[System.Windows.Automation.AutomationElement]
foreach($w in $ae::RootElement.FindAll([System.Windows.Automation.TreeScope]::Children,[System.Windows.Automation.Condition]::TrueCondition)){
  try{ $lines += ("TOP pid=" + $w.Current.ProcessId + " name=[" + $w.Current.Name + "] cls=" + $w.Current.ClassName) }catch{}
}
$b=[System.Windows.Forms.SystemInformation]::VirtualScreen
$bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height); $g=[System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
$bmp.Save('C:\DE_ui\shots\chk_state_screen.png',[System.Drawing.Imaging.ImageFormat]::Png)
$w=1600; $h=[int]($b.Height*$w/$b.Width); $small=New-Object System.Drawing.Bitmap($w,$h)
$g2=[System.Drawing.Graphics]::FromImage($small); $g2.InterpolationMode=[System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g2.DrawImage($bmp,0,0,$w,$h); $small.Save('C:\DE_ui\shots\chk_state_small.jpg',[System.Drawing.Imaging.ImageFormat]::Jpeg)
$g.Dispose();$bmp.Dispose();$g2.Dispose();$small.Dispose()
$lines | Out-File $log -Encoding utf8
'CHK_DONE' | Out-File 'C:\DE_ui\out\chk_done.txt' -Encoding utf8
