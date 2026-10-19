$ErrorActionPreference='Continue'
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U32TL {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
}
"@
[U32TL]::SetProcessDPIAware() | Out-Null
$out='C:\DE_ui\out'; $shot='C:\DE_ui\shots'
function Shot([string]$name){
  $b=[System.Windows.Forms.SystemInformation]::VirtualScreen
  $bmp=New-Object System.Drawing.Bitmap($b.Width,$b.Height); $g=[System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size)
  $bmp.Save("$shot\$name`_screen.png",[System.Drawing.Imaging.ImageFormat]::Png)
  $w=1600; $h=[int]($b.Height*$w/$b.Width); $small=New-Object System.Drawing.Bitmap($w,$h)
  $g2=[System.Drawing.Graphics]::FromImage($small); $g2.InterpolationMode=[System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g2.DrawImage($bmp,0,0,$w,$h); $small.Save("$shot\$name`_small.jpg",[System.Drawing.Imaging.ImageFormat]::Jpeg)
  $g.Dispose();$bmp.Dispose();$g2.Dispose();$small.Dispose()
}
$ae=[System.Windows.Automation.AutomationElement]
$script:log=@()
function DumpWindows($tag){
  foreach($w in $ae::RootElement.FindAll([System.Windows.Automation.TreeScope]::Children,[System.Windows.Automation.Condition]::TrueCondition)){
    try{ $script:log += ("TOP[$tag] pid=" + $w.Current.ProcessId + " name=[" + $w.Current.Name + "] cls=" + $w.Current.ClassName + " rect=" + $w.Current.BoundingRectangle) }catch{}
  }
}
function UiaDumpTop($name,$pat){
  $log="$shot\$name`_uia.txt"; Set-Content -Path $log -Value '' -Encoding UTF8
  foreach($w in $ae::RootElement.FindAll([System.Windows.Automation.TreeScope]::Children,[System.Windows.Automation.Condition]::TrueCondition)){
    try{
      if($w.Current.Name -like $pat){
        $script:cnt=0
        function W($el,$d){
          if($d -gt 8 -or $script:cnt -gt 1200){ return }
          $script:cnt++
          try{
            $ct=$el.Current.ControlType.ProgrammaticName -replace 'ControlType\.',''
            $r=$el.Current.BoundingRectangle
            Add-Content -Path $log -Value ('{0}{1}|{2}|id={3}|en={4}|{5:0},{6:0},{7:0},{8:0}' -f ('  '*$d),$ct,$el.Current.Name,$el.Current.AutomationId,$el.Current.IsEnabled,[int]$r.X,[int]$r.Y,[int]$r.Width,[int]$r.Height) -Encoding UTF8
          }catch{}
          foreach($k in $el.FindAll([System.Windows.Automation.TreeScope]::Children,[System.Windows.Automation.Condition]::TrueCondition)){ W $k ($d+1) }
        }
        W $w 0
        return $script:cnt
      }
    }catch{}
  }
  return 0
}
$base="C:\Program Files (x86)\Moog\AeroTEST"
$tools=@(
  @{n='t_smcmgr'; exe=(Join-Path $base "SMC Proxy Manager\SmcProxyManager.exe"); pat='*SMC*'},
  @{n='t_acsdump'; exe=(Join-Path $base "SmarTEST Tools\AcsDump.exe"); pat='*Acs*'},
  @{n='t_secsrv'; exe=(Join-Path $base "SmarTEST Tools\SecurityServer.exe"); pat='*Security*'}
)
foreach($t in $tools){
  $script:log += ('--- launch ' + $t.exe + ' ---')
  if(Test-Path $t.exe){
    $proc=Start-Process -FilePath $t.exe -WorkingDirectory (Split-Path $t.exe) -PassThru
    Start-Sleep -Seconds 8
    Shot $t.n
    $n=UiaDumpTop $t.n $t.pat
    $script:log += ($t.n + ' uia_nodes=' + $n)
    DumpWindows $t.n
    # 关闭该进程窗口
    $p2=Get-Process -Id $proc.Id -ErrorAction SilentlyContinue
    if($p2){ try{ $p2.CloseMainWindow() | Out-Null; Start-Sleep -Seconds 3 }catch{}; if(-not $p2.HasExited){ Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue }; $script:log += ('closed pid=' + $proc.Id) }
  } else { $script:log += ('MISSING: ' + $t.exe) }
}
$script:log | Out-File "$out\tools_log.txt" -Encoding utf8
'TOOLS_DONE' | Out-File "$out\tools_done.txt" -Encoding utf8
