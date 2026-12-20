# PowerPoint ile her slaytı PNG'ye çevirir: powershell -File pptx_png.ps1 <pptx> <klasör>
param([string]$pptx, [string]$out)
New-Item -ItemType Directory -Force $out | Out-Null
Get-ChildItem $out -Filter *.png | Remove-Item -Force -Confirm:$false
$pp = New-Object -ComObject PowerPoint.Application
$p = $pp.Presentations.Open((Resolve-Path $pptx).Path, $true, $false, $false)
$i = 1
foreach ($s in $p.Slides) { $s.Export((Join-Path $out ("slayt_{0:D2}.png" -f $i)), "PNG", 1600, 900); $i++ }
$p.Close()
$pp.Quit()
[System.Runtime.InteropServices.Marshal]::ReleaseComObject($pp) | Out-Null
"bitti $($i-1) slayt"
