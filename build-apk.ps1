# Rebuilds EPSIECSchedPlanManage and copies the signed APK to this folder as EPSIECSchedPlanManage.apk.
# Right-click this file > Run with PowerShell.
# Uses the build tools in C:\PocketDictate-tools (nothing system-wide) and Node.js.
# Change the app by editing www\index.html, then run this again.
$ErrorActionPreference = 'Stop'
Set-Location -Path $PSScriptRoot
try {
    $env:JAVA_HOME = 'C:\PocketDictate-tools\jdk'
    $env:ANDROID_HOME = 'C:\PocketDictate-tools\sdk'
    $env:ANDROID_SDK_ROOT = 'C:\PocketDictate-tools\sdk'
    $env:GRADLE_USER_HOME = 'C:\PocketDictate-tools\gradle-home'
    $env:Path = "$env:JAVA_HOME\bin;" + [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')

    if (-not (Test-Path 'node_modules\@capacitor\android')) {
        Write-Host 'Installing Capacitor (first run only)...'
        & npm.cmd install --no-audit --no-fund
        if ($LASTEXITCODE -ne 0) { throw "npm install failed (exit code $LASTEXITCODE)" }
    }

    Write-Host 'Copying www\index.html into the Android project...'
    & npx.cmd cap sync android
    if ($LASTEXITCODE -ne 0) { throw "cap sync failed (exit code $LASTEXITCODE)" }

    Write-Host 'Building the release APK (the first build downloads Gradle and takes several minutes)...'
    Push-Location android
    & .\gradlew.bat assembleRelease --console=plain
    $code = $LASTEXITCODE
    Pop-Location
    if ($code -ne 0) { throw "Build failed (exit code $code)" }

    $apk = 'android\app\build\outputs\apk\release\app-release.apk'
    if (-not (Test-Path $apk)) { throw 'No signed APK was produced. Check that the EPSIECSchedPlanManage-signing folder is beside this project folder.' }
    Copy-Item -Force $apk 'EPSIECSchedPlanManage.apk'
    Write-Host ""
    Write-Host "Done: $PSScriptRoot\EPSIECSchedPlanManage.apk" -ForegroundColor Green
}
catch {
    Write-Host ""
    Write-Host "ERROR: $_" -ForegroundColor Red
}
if (-not $env:EPSIEC_NO_PAUSE) { Read-Host 'Press Enter to close' }
