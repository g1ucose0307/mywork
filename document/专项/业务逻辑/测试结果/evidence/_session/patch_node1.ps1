$ErrorActionPreference = "Stop"
$hostXml = "C:\Program Files (x86)\Moog\AeroTEST\hw_config.xml"
$emuXml  = "C:\Program Files (x86)\Moog\AeroTEST\SmarTEST Hardware Emulators\RTFE\hw_config.xml"
$bakDir  = "C:\Users\Geng\Desktop\test\test\evidence\_session"
Copy-Item $hostXml (Join-Path $bakDir "hw_config.host.before-node1.xml") -Force
Copy-Item $emuXml  (Join-Path $bakDir "hw_config.emu.before-node1.xml") -Force
function Patch([string]$path) {
  $bytes = [IO.File]::ReadAllBytes($path)
  $txt = [Text.Encoding]::UTF8.GetString($bytes)
  $old = "<Node Number=`" 1`" Enabled=`"NOT_AVAILABLE`" IP=`"0.0.0.0`" Port=`" 0`" />"
  $new = "<Node Number=`" 1`" Enabled=`"YES`" IP=`"127.0.0.1`" Port=`" 8000`" />"
  if ($txt.IndexOf($old) -lt 0) { throw "pattern not found in $path" }
  $txt2 = $txt.Replace($old, $new)
  $utf8 = New-Object System.Text.UTF8Encoding $false
  [IO.File]::WriteAllText($path, $txt2, $utf8)
}
Patch $hostXml
Patch $emuXml
"OK"
Get-Content $hostXml | Select-Object -First 6
