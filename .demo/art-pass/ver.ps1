param([string]$Pass='uno', [string]$DataDir='data', [string]$Preview='preview.gd', [string]$Join='/start cafe_tostadas --bot simple')
$ErrorActionPreference='Stop'
$art=(Resolve-Path '.demo/art-pass').Path
$env:CAFE_RENDER=(New-Item -ItemType Directory -Force (Join-Path $art $Pass)).FullName
$env:LOG='info'
$log=Join-Path $env:CAFE_RENDER 'servidor.log'
$server=Start-Process '.demo/bin/hurrycurry-server.exe' -ArgumentList "--listen 127.0.0.1:0 --data-dir `"$DataDir`" --skip-voting" -WindowStyle Hidden -PassThru -RedirectStandardError $log
try {
  for ($i=0;$i -lt 70;$i++){
    Start-Sleep -Milliseconds 100
    $line=Select-String -LiteralPath $log -Pattern 'Listening for websockets on (127\.0\.0\.1:\d+)'
    if ($line){$url='ws://'+$line.Matches[0].Groups[1].Value;break}
    if($server.HasExited){throw 'Servidor detenido'}
  }
  if (!$url){throw 'Falta el puerto de prueba'}
  $ErrorActionPreference='Continue'
  & .demo/godot/Godot_v4.7-stable_win64_console.exe --path client --resolution 1440x810 --max-fps 50 --audio-driver Dummy --log-file "$env:CAFE_RENDER/juego.log" --script "$art/$Preview" -- $url --join-command $Join *> "$env:CAFE_RENDER/consola.log"
  $result=$LASTEXITCODE
  Get-Content "$env:CAFE_RENDER/juego.log" | Select-String 'QA:|Parse Error|SCRIPT ERROR|SHADER ERROR' | Select-Object -First 24
  exit $result
} finally {if(!$server.HasExited){$server.Kill()}}
