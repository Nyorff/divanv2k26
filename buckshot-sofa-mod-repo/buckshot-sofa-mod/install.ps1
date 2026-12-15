$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
try {
  if (!(Test-Path -LiteralPath (Join-Path $here 'Buckshot Roulette.exe'))) { throw 'Положи файлы мода в папку с Buckshot Roulette.exe' }
  foreach ($f in 'sofa_mod.gd', 'sofa.glb') {
    if (!(Test-Path -LiteralPath (Join-Path $here $f))) { throw "Не хватает файла $f" }
  }
  $cfg = Join-Path $here 'override.cfg'
  if ((Test-Path -LiteralPath $cfg) -and !((Get-Content -LiteralPath $cfg -Raw) -match 'SofaMod')) {
    Copy-Item -LiteralPath $cfg -Destination "$cfg.old" -Force
  }
  $gd = (Join-Path $here 'sofa_mod.gd').Replace('\', '/')
  $text = "[autoload]`n`nSofaMod=`"*$gd`"`n"
  [IO.File]::WriteAllText($cfg, $text, (New-Object Text.UTF8Encoding($false)))
  Write-Host 'Готово! Мод подключён, файлы игры не менялись. Запускай игру.' -ForegroundColor Green
} catch {
  Write-Host "Ошибка: $($_.Exception.Message)" -ForegroundColor Red
}
