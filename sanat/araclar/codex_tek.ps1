# Katran: tek Codex çizim işi, yedek koşucu YOK (çift kota harcamasın). Çıktı kopyalanamazsa
# görsel ~/.codex/generated_images altında kalır; log'dan yolunu bulup alırız.
param([string]$d, [string]$model = 'gpt-6.3-astra')
$OutputEncoding = New-Object System.Text.UTF8Encoding $false
# gpt-6.3-astra npm CLI 0.165'te ChatGPT hesabıyla açılmıyor; masaüstü Codex'in yeni codex.exe'sini kullan
$cx = $null
foreach ($pk in (Get-AppxPackage 'OpenAI.Codex' -ErrorAction SilentlyContinue)) { $c = Join-Path $pk.InstallLocation 'app\resources\codex.exe'; if (Test-Path $c) { $cx = $c } }
if (-not $cx) { $cx = 'codex' }
$imgs = @()
foreach ($f in (Get-Content "$d\refs.txt" | Where-Object { $_.Trim() })) { $imgs += '-i'; $imgs += (Join-Path $d $f.Trim()) }
$off = @()
foreach ($pl in 'codex-app-tools@openai-bundled','visualize@openai-bundled','caveman@caveman','superpowers@superpowers-marketplace','browser@openai-bundled','unified-computer-use@openai-bundled','computer-use@openai-bundled') { $off += '-c'; $off += "plugins.""$pl"".enabled=false" }
foreach ($m in 'node_repl','pixellab','elevenlabs') { $off += '-c'; $off += "mcp_servers.$m.enabled=false" }
$off += '--disable'; $off += 'apps'
Get-Content -Raw -Encoding UTF8 "$d\istem.txt" | & $cx exec --ephemeral -m $model @off -c 'model_reasoning_effort="low"' --skip-git-repo-check -s workspace-write -C $d @imgs - *> "$d\log.txt"
"bitti $d exit=$LASTEXITCODE"
