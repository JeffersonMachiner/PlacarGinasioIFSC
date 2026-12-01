# Ajusta o AndroidManifest.xml para o app poder falar com o servidor (HTTP).
$p = Join-Path $PSScriptRoot 'android\app\src\main\AndroidManifest.xml'
if (-not (Test-Path $p)) { Write-Host 'AndroidManifest.xml nao encontrado. O flutter create falhou?'; exit 1 }

$t = [IO.File]::ReadAllText($p)
$nl = [Environment]::NewLine

if ($t -notmatch 'permission\.INTERNET') {
    $perm = '<uses-permission android:name="android.permission.INTERNET" />'
    $t = $t -replace '<application', ($perm + $nl + '    <application')
    Write-Host 'Permissao INTERNET adicionada.'
} else { Write-Host 'Permissao INTERNET ja existia.' }

if ($t -notmatch 'usesCleartextTraffic') {
    $t = $t -replace '<application', '<application android:usesCleartextTraffic="true"'
    Write-Host 'usesCleartextTraffic adicionado.'
} else { Write-Host 'usesCleartextTraffic ja existia.' }

[IO.File]::WriteAllText($p, $t, (New-Object Text.UTF8Encoding $false))
