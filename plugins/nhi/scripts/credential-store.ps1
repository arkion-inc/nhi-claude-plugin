# ─────────────────────────────────────────────────────────────────────────────
# NHI Credential Store — Windows Credential Manager
# Usage:
#   credential-store.ps1 save-endpoint <url>
#   credential-store.ps1 save-key <service_key>
#   credential-store.ps1 get-endpoint
#   credential-store.ps1 get-key
#   credential-store.ps1 delete
#   credential-store.ps1 has-credentials
# ─────────────────────────────────────────────────────────────────────────────
param(
    [Parameter(Position = 0)]
    [string]$Command = "help",
    [Parameter(Position = 1)]
    [string]$Value = ""
)

$ErrorActionPreference = "Stop"

$TargetEndpoint = "nhi-mcp/nhi_endpoint"
$TargetKey = "nhi-mcp/nhi_service_key"

# ── Save credential using cmdkey ─────────────────────────────────────────────
function Save-Credential {
    param([string]$Target, [string]$Secret)
    # Remove existing
    cmdkey /delete:$Target 2>$null | Out-Null
    # Add new — using /generic for non-domain credentials
    $result = cmdkey /generic:$Target /user:"nhi-mcp" /pass:$Secret 2>&1
    if ($LASTEXITCODE -ne 0) {
        # Fallback: use file-based storage
        Save-CredentialFile $Target $Secret
    }
}

# ── Get credential using PowerShell ──────────────────────────────────────────
function Get-StoredCredential {
    param([string]$Target)

    # Try reading via CredentialManager module if available
    if (Get-Module -ListAvailable -Name "CredentialManager" -ErrorAction SilentlyContinue) {
        try {
            $cred = Get-StoredCredential -Target $Target -ErrorAction Stop
            if ($cred) {
                return $cred.GetNetworkCredential().Password
            }
        }
        catch { }
    }

    # Fallback: file-based
    return Get-CredentialFile $Target
}

# ── Delete credentials ───────────────────────────────────────────────────────
function Remove-Credentials {
    cmdkey /delete:$TargetEndpoint 2>$null | Out-Null
    cmdkey /delete:$TargetKey 2>$null | Out-Null
    # Also clean file fallback
    Remove-CredentialFile
}

# ── File-based fallback (plaintext with user-only ACL) ───────────────────────
$CredDir = Join-Path $env:USERPROFILE ".nhi"
$CredFile = Join-Path $CredDir "credentials"

function Ensure-CredDir {
    if (-not (Test-Path $CredDir)) {
        $dir = New-Item -ItemType Directory -Path $CredDir -Force
        $acl = Get-Acl $CredDir
        $acl.SetAccessRuleProtection($true, $false)
        $rule = New-Object System.Security.AccessControl.FileSystemAccessRule(
            $env:USERNAME, "FullControl", "ContainerInherit,ObjectInherit", "None", "Allow"
        )
        $acl.SetAccessRule($rule)
        Set-Acl $CredDir $acl
    }
}

function Save-CredentialFile {
    param([string]$Target, [string]$Secret)
    Ensure-CredDir
    $lines = @()
    if (Test-Path $CredFile) {
        $lines = Get-Content $CredFile | Where-Object { -not $_.StartsWith("$Target=") }
    }
    $lines += "$Target=$Secret"
    $lines | Set-Content $CredFile -Force
    $acl = Get-Acl $CredFile
    $acl.SetAccessRuleProtection($true, $false)
    $rule = New-Object System.Security.AccessControl.FileSystemAccessRule(
        $env:USERNAME, "FullControl", "None", "None", "Allow"
    )
    $acl.SetAccessRule($rule)
    Set-Acl $CredFile $acl
}

function Get-CredentialFile {
    param([string]$Target)
    if (Test-Path $CredFile) {
        $line = Get-Content $CredFile | Where-Object { $_.StartsWith("$Target=") } | Select-Object -First 1
        if ($line) {
            return $line.Substring($Target.Length + 1)
        }
    }
    return $null
}

function Remove-CredentialFile {
    if (Test-Path $CredFile) {
        Remove-Item $CredFile -Force
    }
}

function Test-HasCredentials {
    $ep = Get-StoredCredential $TargetEndpoint
    $key = Get-StoredCredential $TargetKey
    return ($null -ne $ep -and $ep -ne "" -and $null -ne $key -and $key -ne "")
}

# ── Main dispatch ────────────────────────────────────────────────────────────
switch ($Command) {
    "save-endpoint" {
        if (-not $Value) { Write-Error "Endpoint URL required"; exit 1 }
        Save-Credential $TargetEndpoint $Value
        Write-Output "Endpoint saved to Windows Credential Manager"
        # Warn if cmdkey failed and we fell back to file only
        $verify = cmdkey /list:$TargetEndpoint 2>$null
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "Credential Manager unavailable. Credentials stored in plaintext at $CredFile. Consider installing the CredentialManager PowerShell module for encrypted storage."
        }
    }
    "save-key" {
        if (-not $Value) { Write-Error "Service key required"; exit 1 }
        Save-Credential $TargetKey $Value
        Write-Output "Service key saved to Windows Credential Manager"
        # Warn if cmdkey failed and we fell back to file only
        $verify = cmdkey /list:$TargetKey 2>$null
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "Credential Manager unavailable. Credentials stored in plaintext at $CredFile. Consider installing the CredentialManager PowerShell module for encrypted storage."
        }
    }
    "get-endpoint" {
        $val = Get-StoredCredential $TargetEndpoint
        if ($val) { Write-Output $val }
    }
    "get-key" {
        $val = Get-StoredCredential $TargetKey
        if ($val) { Write-Output $val }
    }
    "delete" {
        Remove-Credentials
        Write-Output "Credentials deleted"
    }
    "has-credentials" {
        if (Test-HasCredentials) {
            Write-Output "true"
        }
        else {
            Write-Output "false"
        }
    }
    "backend" {
        Write-Output "windows-credential-manager"
    }
    default {
        Write-Output "Usage: credential-store.ps1 {save-endpoint|save-key|get-endpoint|get-key|delete|has-credentials|backend} [value]"
    }
}
