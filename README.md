# Multi-Browser Environment & Conflict Testing Utility

An interactive Windows Forms (GUI) utility built in PowerShell for launching isolated **Google Chrome**, **Microsoft Edge**, and **Bing** testing sessions, creating custom Desktop shortcuts, simulating extension/platform and profile lock conflicts, and cleaning up all temporary test artifacts in one click.

## Repository Folder Structure

    Browser-Environment-Test-Utility/
    ├── BrowserTestLauncher.bat    # Double-click launcher (bypasses execution policy & hides console)
    ├── BrowserTestLauncher.ps1    # Main Windows Forms GUI & browser testing logic
    ├── README.md                  # Project documentation & usage guide
    └── index.html                 # GitHub Pages web showcase & direct file downloader

### Runtime Temporary Directory (Auto-Cleaned)

All isolated browser sessions store their temporary state inside Windows' `%TEMP%` directory so your personal browser profiles remain untouched:

    %TEMP%\BrowserTestEnv\
    └── <CustomSessionName>\
        ├── Default\Preferences    # Simulated malformed JSON during Profile Conflict tests
        └── lockfile               # Simulated exclusive file lock during Profile Conflict tests

---

## Key Features

* **Multi-Browser & Bing Support:** Switch between **Google Chrome** (`chrome.exe`), **Microsoft Edge** (`msedge.exe`), or a **Bing Search Session** (`https://bing.com`) from a single dropdown menu.
* **Complete Profile Isolation (`--user-data-dir`):** Keeps test bookmarks, extensions, cookies, and logins completely separated from your primary browser profile.
* **Custom Naming & Renaming:** Automatically generates timestamped session names or accepts any custom name before launching or creating shortcuts.
* **Normal & Private Window Modes:** Supports standard windows as well as `--incognito` (Chrome) and `--inprivate` (Edge).
* **Automatic Cleanup Watcher:** Monitors Direct Launch sessions in the background and automatically deletes the temporary profile folder as soon as you close the test window.
* **Extension & Platform Conflict Simulation:** Tests how extensions and web apps behave under mismatched environment flags—spoofing an ARM ChromeOS User-Agent (`CrOS aarch64`) on Windows alongside `--disable-gpu` and `--enable-logging --v=1`.
* **Local Profile Conflict Test:** Creates a sandboxed profile with malformed `Default\Preferences` JSON and an exclusive lock on `lockfile` to observe how Chrome and Edge handle profile lock and recovery dialogs.
* **One-Click Wipe:** Releases active test file locks, closes running test browser windows (`BrowserTestEnv`), deletes temporary profile directories, and removes generated Desktop shortcuts.

---

## Prerequisites

* **Operating System:** Windows 10 or Windows 11
* **PowerShell:** Windows PowerShell 5.1 (built-in) or PowerShell 7+
* **Browsers:** Google Chrome and/or Microsoft Edge installed in standard 64-bit or 32-bit `Program Files` paths

---

## How to Use

### Option 1: Double-Click GUI Launcher (Recommended)
1. Download or clone this repository so **`BrowserTestLauncher.bat`** and **`BrowserTestLauncher.ps1`** are in the same folder.
2. Double-click **`BrowserTestLauncher.bat`**.
   * *The batch wrapper automatically bypasses local script execution prompts and hides the background console window so only the GUI appears.*
3. In the GUI window:
   * **Step 1:** Choose your **Target Browser**, customize the **Profile / Shortcut Name**, select **Normal** or **Incognito / InPrivate**, and toggle **Auto-delete temporary profile folder**.
   * **Step 2:** Click one of the five launch or shortcut buttons depending on the test you want to run.
   * **Step 3:** Click **ONE-CLICK WIPE** anytime to close active test browsers, release locks, delete `%TEMP%\BrowserTestEnv`, and remove generated Desktop shortcuts.

### Option 2: Run Directly from PowerShell
1. Open **PowerShell** and navigate to the repository folder:

       cd path\to\Browser-Environment-Test-Utility

2. Allow script execution for your current PowerShell session only:

       Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process

3. Start the GUI:

       .\BrowserTestLauncher.ps1

---

## Test Modes Explained

| Button / Action | What It Does |
| :--- | :--- |
| **Direct Launch: Clean Profile** | Opens an isolated Normal or Incognito/InPrivate browser window with `--no-first-run` and optional auto-cleanup when closed. |
| **Create Shortcut: Clean (No Ext)** | Creates a named `.lnk` shortcut on your Desktop configured with `--disable-extensions` and an isolated `--user-data-dir`. |
| **Direct Launch: Ext/Platform Conflict** | Launches an isolated session spoofing a ChromeOS ARM User-Agent (`CrOS aarch64`) on Windows with `--disable-gpu` and `--enable-logging --v=1`. |
| **Create Shortcut: Ext/Platform Conflict** | Saves the platform/extension conflict flag set as a reusable Desktop shortcut. |
| **Direct Launch: Local Profile Conflict Test** | Writes invalid JSON to `Default\Preferences` and locks `lockfile` inside a temporary profile folder to test browser profile recovery behavior. |
| **ONE-CLICK WIPE** | Releases simulated file locks, stops only browser processes tied to `BrowserTestEnv`, deletes the temp directory, and removes test shortcuts from your Desktop. |

---

## Hosting `index.html` on GitHub Pages

1. Push all files (`BrowserTestLauncher.bat`, `BrowserTestLauncher.ps1`, `README.md`, and `index.html`) to the root of your GitHub repository.
2. Open your repository on GitHub and go to **Settings** -> **Pages**.
3. Under **Build and deployment**, set **Source** to **Deploy from a branch**, select **`main`** and **`/ (root)`**, and click **Save**.
4. Your interactive download portal will go live at `https://<your-username>.github.io/<your-repo-name>/`.

---

## Disclaimer

* **Local Testing & Troubleshooting Only:** This utility is intended strictly for local software testing, browser troubleshooting, and extension compatibility debugging on personal computers.
* **Network Traffic Visibility:** Local command-line flags, temporary profiles, and Incognito/InPrivate windows only control what data is saved locally on your hard drive. They do not hide network activity from Wi-Fi routers, Internet Service Providers (ISPs), visited websites, or network monitoring systems.
* **Managed Devices:** On school- or enterprise-managed computers, administrator policies (`chrome://policy` and `edge://policy`) enforced via Windows Registry, Group Policy, or MDM override user-level command-line flags and shortcuts.
