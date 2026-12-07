$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
if (Test-Path 'android') {
    Write-Host 'Android is already configured. Run flutter pub get, then flutter run.'
    exit 0
}
flutter create --platforms=android --project-name sneaker_app .
if ($LASTEXITCODE -ne 0) { throw 'Flutter platform setup failed.' }
$manifestPath = Join-Path $PSScriptRoot 'android/app/src/main/AndroidManifest.xml'
$manifest = [System.IO.File]::ReadAllText($manifestPath)
if (-not $manifest.Contains('android.permission.INTERNET')) {
    $manifest = $manifest.Replace('<application', '<uses-permission android:name="android.permission.INTERNET" />' + [Environment]::NewLine + '    <application')
    [System.IO.File]::WriteAllText($manifestPath, $manifest)
}
Write-Host 'Android setup complete. Run flutter run with an emulator or phone connected.'
