# EPSIECSchedPlanManage

A one-screen schedule planner for Android, made for the Intensive English Centre (IEC) at a Western Australian primary school. It shows the next three days, the week, the month, the term and the semester as tabs, with Notes, Ask Claude and Schedule panels underneath.

The app holds **no school data**. Everything loads at runtime from the owner's own Google Apps Script web app, using a web app address and app key typed into the app's Schedule panel and kept only on the phone. Without those it shows a welcome card and nothing else.

## Install (Obtainium)

1. Install **Obtainium** from [F-Droid](https://f-droid.org/packages/dev.imranr.obtainium.fdroid/) or [its GitHub releases](https://github.com/ImranR98/Obtainium/releases).
2. In Obtainium tap **Add app**, paste `https://github.com/MustahBinnett/EPSIECSchedPlanManage` and tap **Add**, then **Install**.

The APK is also attached to each [release](https://github.com/MustahBinnett/EPSIECSchedPlanManage/releases).

## How it is built

- The whole app is one page, `www/index.html`, wrapped as an Android app with [Capacitor](https://capacitorjs.com/) 9.
- `CapacitorHttp` is enabled so requests to Google Apps Script go through native HTTP rather than the browser (no CORS limits).
- Portrait only; navy status bar with light icons; the only permission is internet access.
- The launcher icon is original artwork drawn by `tools/gen_icon.py`.

To rebuild on Windows: edit `www/index.html`, then right-click `build-apk.ps1` > **Run with PowerShell**. It needs Node.js 24+, JDK 21 and the Android SDK, and a release keystore kept outside the repo.

## Licence

[MIT](LICENSE)
