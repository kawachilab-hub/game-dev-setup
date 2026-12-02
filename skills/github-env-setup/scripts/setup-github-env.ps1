[CmdletBinding()]
param(
    [switch]$SkipAuth,
    [switch]$ForceGitConfig,
    [switch]$DryRun,
    [string]$GhVersion = "latest"
)

$ErrorActionPreference = "Stop"

function Refresh-SessionPath {
    $machinePath = [Environment]::GetEnvironmentVariable("Path", "Machine")
    $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
    $parts = @($userPath, $machinePath, $env:PATH) -join ";" -split ";" | Where-Object { $_ -and $_.Trim() -ne "" }
    $unique = [System.Collections.Generic.List[string]]::new()
    foreach ($p in $parts) {
        if (-not $unique.Contains($p)) {
            $unique.Add($p)
        }
    }
    $env:PATH = $unique -join ";"
}

function Add-UserPathEntry {
    param([Parameter(Mandatory = $true)][string]$Dir)
    $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
    $entries = @()
    if ($userPath) {
        $entries = ($userPath -split ";") | Where-Object { $_ -and $_.Trim() -ne "" }
    }
    if ($entries -notcontains $Dir) {
        $newPath = ($entries + $Dir) -join ";"
        if ($DryRun) {
            Write-Host "[DryRun] Would add to User Path: $Dir"
        } else {
            [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
            Write-Host "[OK] Added to User Path: $Dir"
        }
    }
    Refresh-SessionPath
}

function Ensure-MinGit {
    Refresh-SessionPath
    $gitCmd = Get-Command git -ErrorAction SilentlyContinue
    if ($gitCmd) {
        $ver = & git --version
        Write-Host "[OK] Git already installed: $ver ($($gitCmd.Source))"
        return
    }

    $winget = Get-Command winget -ErrorAction SilentlyContinue
    if (-not $winget) {
        throw "winget was not found. Please install App Installer from Microsoft Store or install MinGit manually."
    }

    if ($DryRun) {
        Write-Host "[DryRun] Would install Git.MinGit via winget"
        return
    }

    Write-Host "[INFO] Installing Git.MinGit via winget..."
    & winget install --id Git.MinGit -e --source winget --accept-source-agreements --accept-package-agreements
    if ($LASTEXITCODE -ne 0) {
        throw "winget install Git.MinGit failed with exit code $LASTEXITCODE"
    }
    Refresh-SessionPath

    $gitCmdAfter = Get-Command git -ErrorAction SilentlyContinue
    if (-not $gitCmdAfter) {
        throw "MinGit installed, but git.exe was not found in PATH."
    }
    Write-Host "[OK] Installed $(& git --version)"
}

function Ensure-GitHubCli {
    Refresh-SessionPath
    $ghCmd = Get-Command gh -ErrorAction SilentlyContinue
    if ($ghCmd) {
        $ver = (& gh --version | Select-Object -First 1)
        Write-Host "[OK] GitHub CLI already installed: $ver ($($ghCmd.Source))"
        return
    }

    $dest = Join-Path $env:LOCALAPPDATA "Programs\gh"
    $bin = Join-Path $dest "bin"
    $ghExe = Join-Path $bin "gh.exe"
    if (Test-Path $ghExe) {
        Add-UserPathEntry -Dir $bin
        Write-Host "[OK] Found existing gh.exe at $ghExe"
        return
    }

    $apiUrl = if ($GhVersion -eq "latest") {
        "https://api.github.com/repos/cli/cli/releases/latest"
    } else {
        $tag = if ($GhVersion.StartsWith("v")) { $GhVersion } else { "v$GhVersion" }
        "https://api.github.com/repos/cli/cli/releases/tags/$tag"
    }

    if ($DryRun) {
        Write-Host "[DryRun] Would download portable GitHub CLI from $apiUrl into $dest and add $bin to User Path"
        return
    }

    Write-Host "[INFO] Fetching GitHub CLI release metadata ($GhVersion)..."
    $release = Invoke-RestMethod -Uri $apiUrl -Headers @{ "User-Agent" = "game-dev-setup" }
    $verNum = $release.tag_name.TrimStart("v")
    $zipName = "gh_${verNum}_windows_amd64.zip"
    $chkName = "gh_${verNum}_checksums.txt"

    $zipAsset = $release.assets | Where-Object { $_.name -eq $zipName } | Select-Object -First 1
    $chkAsset = $release.assets | Where-Object { $_.name -eq $chkName } | Select-Object -First 1
    if (-not $zipAsset -or -not $chkAsset) {
        throw "Could not find $zipName or $chkName in release $($release.tag_name)."
    }

    $tmp = Join-Path $env:TEMP ("gh_install_" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    try {
        $zipPath = Join-Path $tmp $zipName
        $chkPath = Join-Path $tmp $chkName
        Write-Host "[INFO] Downloading $zipName..."
        Invoke-WebRequest -Uri $zipAsset.browser_download_url -OutFile $zipPath
        Invoke-WebRequest -Uri $chkAsset.browser_download_url -OutFile $chkPath

        $expectedLine = Get-Content $chkPath | Select-String -SimpleMatch $zipName | Select-Object -First 1
        if (-not $expectedLine) {
            throw "Checksum entry for $zipName not found."
        }
        $expectedHash = (($expectedLine.Line -split "\s+")[0]).ToLower()
        $actualHash = (Get-FileHash $zipPath -Algorithm SHA256).Hash.ToLower()
        if ($actualHash -ne $expectedHash) {
            throw "SHA256 mismatch for ${zipName}: actual=$actualHash expected=$expectedHash"
        }

        if (Test-Path $dest) {
            Remove-Item -Recurse -Force $dest
        }
        Expand-Archive -Path $zipPath -DestinationPath $dest -Force
        Add-UserPathEntry -Dir $bin
        Write-Host "[OK] Installed $(& $ghExe --version | Select-Object -First 1)"
    } finally {
        if (Test-Path $tmp) {
            Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
        }
    }
}

function Ensure-GitHubAuth {
    if ($SkipAuth) {
        Write-Host "[SKIP] Skipping GitHub authentication (-SkipAuth)."
        return $false
    }

    $ghCmd = Get-Command gh -ErrorAction SilentlyContinue
    if (-not $ghCmd) {
        Write-Host "[INFO] gh is not installed yet; skipping auth check."
        return $false
    }

    $prevErrPref = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    & gh auth status *> $null
    $isAuthed = ($LASTEXITCODE -eq 0)
    $ErrorActionPreference = $prevErrPref

    if ($isAuthed) {
        Write-Host "[OK] GitHub CLI is already authenticated."
        return $true
    }

    if ($DryRun) {
        Write-Host "[DryRun] Would run: gh auth login --hostname github.com --git-protocol https --web"
        return $false
    }

    Write-Host "[INFO] Launching GitHub browser authentication..."
    Write-Host "[INFO] Open https://github.com/login/device in your logged-in Chrome browser and enter the one-time code."
    & gh auth login --hostname github.com --git-protocol https --web
    if ($LASTEXITCODE -ne 0) {
        throw "gh auth login failed with exit code $LASTEXITCODE"
    }
    return $true
}

function Set-GitConfigIfNeeded {
    param(
        [Parameter(Mandatory = $true)][string]$Key,
        [Parameter(Mandatory = $true)][string]$Value
    )

    $prevErrPref = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    $current = & git config --global --get $Key 2>$null
    $ErrorActionPreference = $prevErrPref

    if ($current -and -not $ForceGitConfig) {
        Write-Host "[OK] git config $Key already set: $current"
        return
    }

    if ($DryRun) {
        Write-Host "[DryRun] Would run: git config --global $Key $Value"
        return
    }

    & git config --global $Key $Value
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to set git config $Key"
    }
    Write-Host "[OK] Set git config $Key = $Value"
}

function Configure-Git {
    param([bool]$IsAuthed)

    $gitCmd = Get-Command git -ErrorAction SilentlyContinue
    if (-not $gitCmd) {
        Write-Host "[INFO] git is not installed yet; skipping git config."
        return
    }

    if ($IsAuthed) {
        if ($DryRun) {
            Write-Host "[DryRun] Would run: gh auth setup-git"
        } else {
            & gh auth setup-git
            Write-Host "[OK] Configured git credential helper via gh auth setup-git"
        }

        $profileJson = & gh api user 2>$null
        if ($LASTEXITCODE -eq 0 -and $profileJson) {
            $profile = $profileJson | ConvertFrom-Json
            $gitName = if ($profile.name) { $profile.name } else { $profile.login }
            $gitEmail = if ($profile.email) { $profile.email } else { "$($profile.id)+$($profile.login)@users.noreply.github.com" }
            Set-GitConfigIfNeeded -Key "user.name" -Value $gitName
            Set-GitConfigIfNeeded -Key "user.email" -Value $gitEmail
        }
    } else {
        Write-Host "[INFO] Skipping user.name / user.email auto-detection (not authenticated)."
    }

    Set-GitConfigIfNeeded -Key "init.defaultBranch" -Value "main"
    Set-GitConfigIfNeeded -Key "core.autocrlf" -Value "input"
}

Write-Host "=== Game Dev GitHub Environment Setup ==="
Ensure-MinGit
Ensure-GitHubCli
$authed = Ensure-GitHubAuth
Configure-Git -IsAuthed $authed

Write-Host ""
Write-Host "=== Verification Summary ==="
if (Get-Command git -ErrorAction SilentlyContinue) {
    Write-Host ("git: " + (& git --version))
    & git config --global --list
}
if (Get-Command gh -ErrorAction SilentlyContinue) {
    Write-Host ("gh:  " + (& gh --version | Select-Object -First 1))
    $prevErrPref = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    & gh auth status
    $ErrorActionPreference = $prevErrPref
}
Write-Host ""
Write-Host "Note: Restart already-open terminals or IDEs to pick up updated User PATH."
