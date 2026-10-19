$diag=@()
$diag += 'psver=' + $PSVersionTable.PSVersion.ToString()
$script:lines=New-Object System.Collections.Generic.List[string]
$script:count=0
function Walk($d){
  if($d -gt 3){ return }
  $script:count++
  $script:lines.Add(('line {0}' -f $d))
  Walk ($d+1)
}
Walk 0
$diag += 'count=' + $script:count
$diag += 'lines=' + $script:lines.Count
$diag += 'type=' + $(if($script:lines){$script:lines.GetType().FullName}else{'NULL'})
$diag | Out-File 'C:\DE_ui\diag.txt' -Encoding utf8
$script:lines | Out-File 'C:\DE_ui\diag_lines.txt' -Encoding utf8
