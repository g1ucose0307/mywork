$root='D:\DE-evidence\E-04-20261007-uiwalk2'
Copy-Item 'C:\DE_ui\pack\E04_README.md' "$root\README.md" -Force
$lines=@()
Get-ChildItem $root -Recurse -File | Where-Object { $_.Name -ne 'SHA256SUMS' } | Sort-Object FullName | ForEach-Object {
  $rel=$_.FullName.Substring($root.Length+1).Replace('\','/')
  $lines += ((Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToLower() + '  ' + $rel)
}
[System.IO.File]::WriteAllLines("$root\SHA256SUMS",$lines,[System.Text.Encoding]::ASCII)
Write-Output ('E04 files=' + $lines.Count)
