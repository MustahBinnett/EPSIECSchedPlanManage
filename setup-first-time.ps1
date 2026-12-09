# One-off setup for EPSIECSchedPlanManage. Safe to run again: each step skips itself if already done.
# Creates the signing key, builds the APK, makes the git repo, publishes release v1.0 and
# installs on a USB-connected phone if one is found.
$ErrorActionPreference = 'Stop'
Set-Location -Path $PSScriptRoot
Start-Transcript -Path "$PSScriptRoot\setup.log" -Force | Out-Null
$Tools   = 'C:\PocketDictate-tools'
$SignDir = Join-Path (Split-Path $PSScriptRoot -Parent) 'EPSIECSchedPlanManage-signing'
$Repo    = 'MustahBinnett/EPSIECSchedPlanManage'
function Step($t) { Write-Host ""; Write-Host "=== $t" -ForegroundColor Cyan }
function RefreshPath { $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User') }
try {
    Step 'Checking build tools'
    foreach ($p in "$Tools\jdk\bin\keytool.exe", "$Tools\sdk") { if (-not (Test-Path $p)) { throw "Missing $p" } }
    Write-Host "JDK and Android SDK found in $Tools"

    Step 'Checking Node.js (needs version 24 or newer)'
    RefreshPath
    $nodeOk = $false
    if (Get-Command node -ErrorAction SilentlyContinue) {
        $v = (& node -v).TrimStart('v'); Write-Host "Node.js $v found"
        if ([int]($v.Split('.')[0]) -ge 24) { $nodeOk = $true }
    }
    if (-not $nodeOk) {
        Write-Host 'Installing Node.js LTS with winget...'
        & winget install --id OpenJS.NodeJS.LTS -e --accept-package-agreements --accept-source-agreements
        RefreshPath
        if (-not (Get-Command node -ErrorAction SilentlyContinue)) { throw 'Node.js installed, but this window cannot see it yet. Close this window and run setup-first-time.ps1 again.' }
        Write-Host ("Node.js " + (& node -v) + " ready")
    }

    Step 'Signing key'
    $ks = Join-Path $SignDir 'epsiecschedplanmanage-release.jks'
    if (Test-Path $ks) { Write-Host "Already exists: $ks" }
    else {
        New-Item -ItemType Directory -Force -Path $SignDir | Out-Null
        $chars = (48..57) + (65..90) + (97..122)
        $pw = -join (1..24 | ForEach-Object { [char]($chars | Get-Random) })
        & "$Tools\jdk\bin\keytool.exe" -genkeypair -v -keystore $ks -storetype PKCS12 -alias epsiecschedplanmanage `
            -keyalg RSA -keysize 4096 -validity 10000 -storepass $pw -keypass $pw `
            -dname 'CN=MustahBinnett, OU=EPSIECSchedPlanManage, C=AU'
        if ($LASTEXITCODE -ne 0) { throw 'keytool failed' }
        Set-Content -Encoding ASCII -Path (Join-Path $SignDir 'keystore.properties') -Value @(
            'storeFile=epsiecschedplanmanage-release.jks', "storePassword=$pw", 'keyAlias=epsiecschedplanmanage', "keyPassword=$pw")
        Set-Content -Encoding ASCII -Path (Join-Path $SignDir 'PASSWORD.txt') -Value @(
            'EPSIECSchedPlanManage release signing key', "Keystore: epsiecschedplanmanage-release.jks", 'Alias: epsiecschedplanmanage',
            "Password (store and key): $pw", '', 'BACK UP THIS WHOLE FOLDER. Without it, future versions cannot update the installed app.')
        Write-Host "Created $SignDir"
    }

    Step 'Building the APK'
    $env:EPSIEC_NO_PAUSE = '1'
    & "$PSScriptRoot\build-apk.ps1"
    if (-not (Test-Path "$PSScriptRoot\EPSIECSchedPlanManage.apk")) { throw 'Build did not produce EPSIECSchedPlanManage.apk (see messages above).' }
    $signer = Get-ChildItem "$Tools\sdk\build-tools\*\apksigner.bat" -ErrorAction SilentlyContinue | Sort-Object FullName | Select-Object -Last 1
    if ($signer) { $env:JAVA_HOME = "$Tools\jdk"; & $signer.FullName verify --print-certs "$PSScriptRoot\EPSIECSchedPlanManage.apk" | Select-Object -First 3 }

    Step 'Git repository'
    if (-not (Test-Path '.git')) { & git init -b main | Out-Null }
    & git config user.name 'MustahBinnett'
    & git config user.email '164497813+MustahBinnett@users.noreply.github.com'
    & git add -A
    $tracked = & git diff --cached --name-only
    $bad = $tracked | Where-Object { $_ -match '\.(jks|keystore|apk)$' -or $_ -match 'keystore\.properties|PASSWORD|Code\.gs' }
    if ($bad) { throw "Refusing to commit: $bad" }
    $hits = & git grep -l -I --cached -e 'script.google.com/macros' -e 'sk-ant' -- . ':!setup-first-time.ps1' 2>$null
    if ($hits) { throw "Refusing to commit, secret-looking text in: $hits" }
    if (& git status --porcelain) { & git commit -q -m 'EPSIECSchedPlanManage 1.0: Capacitor Android wrapper for the IEC schedule page' }
    Write-Host ((& git log --oneline -1) -join '')

    Step 'GitHub'
    $ErrorActionPreference = 'Continue'
    $gh = Get-Command gh -ErrorAction SilentlyContinue
    if (-not $gh) { Write-Host 'GitHub CLI (gh) is not installed. Claude will finish the GitHub steps another way.' -ForegroundColor Yellow }
    else {
        $who = (& gh api user --jq .login 2>$null)
        Write-Host "GitHub account in use: $who"
        if ($who -ne 'MustahBinnett') { Write-Host 'gh is installed but not signed in. Claude will finish the GitHub steps another way.' -ForegroundColor Yellow }
        else {
            & gh repo view $Repo 2>$null | Out-Null
            if ($LASTEXITCODE -ne 0) {
                & gh repo create $Repo --public --description 'One-screen IEC schedule planner for Android (Capacitor). Loads its data at runtime; contains no school data.' --source . --remote origin --push
            } else {
                if (-not (& git remote)) { & git remote add origin "https://github.com/$Repo.git" }
                & git push -u origin main
            }
            & gh release view v1.0 --repo $Repo 2>$null | Out-Null
            if ($LASTEXITCODE -ne 0) {
                & gh release create v1.0 "$PSScriptRoot\EPSIECSchedPlanManage.apk" --repo $Repo --title 'EPSIECSchedPlanManage 1.0' --notes 'First release. Install with Obtainium: Add app > https://github.com/MustahBinnett/EPSIECSchedPlanManage > Install.'
            } else { Write-Host 'Release v1.0 already exists.' }
        }
    }

    Step 'Phone (USB)'
    $adb = "$Tools\sdk\platform-tools\adb.exe"
    if (Test-Path $adb) {
        $devs = & $adb devices | Select-Object -Skip 1 | Where-Object { $_ -match '\tdevice$' }
        if ($devs) { & $adb install -r "$PSScriptRoot\EPSIECSchedPlanManage.apk"; & $adb shell monkey -p app.epsiecschedplanmanage -c android.intent.category.LAUNCHER 1 | Out-Null }
        else { Write-Host 'No phone with USB debugging found. Skipping.' }
    } else { Write-Host 'adb not found. Skipping.' }

    Write-Host ""; Write-Host 'SETUP FINISHED' -ForegroundColor Green
}
catch { Write-Host ""; Write-Host "SETUP STOPPED: $_" -ForegroundColor Red }
Stop-Transcript | Out-Null
Read-Host 'Press Enter to close'
