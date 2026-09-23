# Criterion A: enumerate adapters via GetAdaptersInfo -- exactly the same code path fcsdll.dll uses.
# Read-only: no files written, no settings changed, no admin rights required.
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File _getadapters.ps1
# (pure ASCII on purpose, so it runs regardless of console codepage)

$ErrorActionPreference = 'Stop'

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

namespace W {
  public static class Api {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Ansi)]
    public struct ADAPTER_INFO {
      public IntPtr Next;
      public uint ComboIndex;
      [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)] public string AdapterName;
      [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 132)] public string Description;
      public uint AddressLength;
      [MarshalAs(UnmanagedType.ByValArray, SizeConst = 8)] public byte[] Address;
      public uint Index;
      public uint Type;
      public uint DhcpEnabled;
    }

    [DllImport("iphlpapi.dll", CharSet = CharSet.Ansi)]
    public static extern uint GetAdaptersInfo(IntPtr pAdapterInfo, ref uint pOutBufLen);
  }
}
'@

$K1_55 = [byte[]]@(0x3D, 0x78, 0x97, 0xE9, 0xA1, 0x55)
$K1_57 = [byte[]]@(0x3D, 0x78, 0x97, 0xE9, 0xA1, 0x57)
# Machine-specific values are NOT stored in this repo; pass them in via environment variables:
#   $env:OBSERVED_PK     = 'AABB-CCDD-EEFF'   (the Product Key you actually saw)
#   $env:SIBLING_PREFIX  = 'AA-BB-CC-DD-EE'   (prefix of the effective NIC)
$PLACEHOLDER_PK = 'XXXX-XXXX-XXXX'
$OBSERVED = if ($env:OBSERVED_PK) { $env:OBSERVED_PK } else { $PLACEHOLDER_PK }
$SIBLING_PREFIX = if ($env:SIBLING_PREFIX) { $env:SIBLING_PREFIX } else { 'XX-XX-XX-XX-XX' }

function Get-PK([byte[]]$mac, [byte[]]$k1) {
  $b = for ($i = 0; $i -lt 6; $i++) { $mac[$i] -bxor $k1[$i] }
  $s = ($b | ForEach-Object { ([int]$_).ToString('X2') }) -join ''
  return $s.Substring(0, 4) + '-' + $s.Substring(4, 4) + '-' + $s.Substring(8, 4)
}

$size = [uint32]65536
$buf = [System.Runtime.InteropServices.Marshal]::AllocHGlobal(65536)
$rc = [W.Api]::GetAdaptersInfo($buf, [ref]$size)
if ($rc -ne 0) { Write-Host "GetAdaptersInfo returned $rc (need $size bytes)"; exit 1 }

$items = @()
$p = $buf
while ($p -ne [IntPtr]::Zero) {
  $a = [System.Runtime.InteropServices.Marshal]::PtrToStructure($p, [type][W.Api+ADAPTER_INFO])
  $mac = [byte[]]$a.Address[0..5]
  $items += [pscustomobject]@{
    MAC         = (($mac | ForEach-Object { ([int]$_).ToString('X2') }) -join '-')
    AddrLen     = $a.AddressLength
    IfIndex     = $a.Index
    PK_55       = Get-PK $mac $K1_55
    PK_57       = Get-PK $mac $K1_57
    Description = $a.Description
  }
  $p = $a.Next
}
[System.Runtime.InteropServices.Marshal]::FreeHGlobal($buf)

Write-Host ""
Write-Host "GetAdaptersInfo enumeration order (later = wins):"
$n = $items.Count
for ($i = 0; $i -lt $n; $i++) {
  $it = $items[$i]
  $tag = if ($i -eq $n - 1) { '  <== LAST, this is what getProductKey uses' } else { '' }
  Write-Host ("  [{0}] {1,-20} len={2} ifIndex={3,-4} PK(K1[5]=55)={4}  {5}{6}" -f `
    $i, $it.MAC, $it.AddrLen, $it.IfIndex, $it.PK_55, $it.Description, $tag)
}

Write-Host ""
if ($n -eq 0) { Write-Host "no adapters enumerated"; exit 0 }
$last = $items[$n - 1]
Write-Host "effective MAC (last in list)  : $($last.MAC)"
Write-Host "Product Key if K1[5]=55       : $($last.PK_55)"
Write-Host "Product Key if K1[5]=57       : $($last.PK_57)"
Write-Host "Product Key you actually saw  : $OBSERVED"
Write-Host ""
if ($OBSERVED -eq $PLACEHOLDER_PK) {
  Write-Host "=> no OBSERVED_PK given : skipping comparison (set env:OBSERVED_PK to compare)"
} elseif ($last.PK_55 -eq $OBSERVED) {
  Write-Host "=> matches K1[5]=55 : the documented constant is fine; the difference is WHICH adapter got picked"
} elseif ($last.PK_57 -eq $OBSERVED) {
  Write-Host "=> matches K1[5]=57 : this machine's fcsdll.dll uses a different last byte than the 2022R1.2 package"
} else {
  Write-Host "=> matches neither : the adapter set/order now differs from install time (plug/unplug, virtual adapters toggling)"
}
Write-Host ""
$sib = $items | Where-Object { $_.MAC -like "${SIBLING_PREFIX}-*" }
Write-Host "adapters sharing prefix ${SIBLING_PREFIX}:"
if ($sib) { $sib | ForEach-Object { Write-Host "  $($_.MAC)  len=$($_.AddrLen)  $($_.Description)" } }
else { Write-Host "  (none)" }
