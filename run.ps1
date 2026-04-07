# ============================================================
# codex-runner — Quick Start (PowerShell)
# Version: 0.5
# ============================================================
# Usage:
#   Copy env.example to .env, then fill local values.
#   .\run.ps1
#   .\run.ps1 -Prompt "implement auth"
#   .\run.ps1 -RepoPath "D:\Projects\X"
#   .\run.ps1 -SpecsPath "D:\Projects\X-Specs"
# ============================================================

param(
    [string]$EnvFile = ".env",
    [string]$RepoPath = "",
    [string]$SpecsPath = "",
    [string]$Prompt = "",
    [string]$Model = "",
    [string]$ApiBase = "",
    [string]$GitName = "",
    [string]$GitEmail = "",
    [string]$ContainerName = "",
    [string]$ApprovalPolicy = "",
    [string]$SandboxMode = "",
    [string]$EnableNetwork = "",
    [string]$ImageTag = "",
    [string]$MemoryLimit = ""
)

function Read-EnvFile {
    param([Parameter(Mandatory = $true)][string]$Path)

    $result = @{}
    foreach ($line in Get-Content -LiteralPath $Path) {
        if ([string]::IsNullOrWhiteSpace($line)) {
            continue
        }

        $trimmedLine = $line.Trim()
        if ($trimmedLine.StartsWith("#")) {
            continue
        }

        $separatorIndex = $trimmedLine.IndexOf("=")
        if ($separatorIndex -lt 1) {
            continue
        }

        $key = $trimmedLine.Substring(0, $separatorIndex).Trim()
        $value = $trimmedLine.Substring($separatorIndex + 1).Trim()

        if (($value.StartsWith('"') -and $value.EndsWith('"')) -or ($value.StartsWith("'") -and $value.EndsWith("'"))) {
            $value = $value.Substring(1, $value.Length - 2)
        }

        $result[$key] = $value
    }

    return $result
}

function Get-ConfigValue {
    param(
        [string]$ParameterValue,
        [hashtable]$EnvValues,
        [string]$Key,
        [string]$DefaultValue = "",
        [bool]$IsRequired = $false
    )

    if (-not [string]::IsNullOrWhiteSpace($ParameterValue)) {
        return $ParameterValue
    }

    if ($EnvValues.ContainsKey($Key) -and -not [string]::IsNullOrWhiteSpace($EnvValues[$Key])) {
        return $EnvValues[$Key]
    }

    if (-not [string]::IsNullOrWhiteSpace($DefaultValue)) {
        return $DefaultValue
    }

    if ($IsRequired) {
        throw "Required configuration value is missing: $Key"
    }

    return ""
}

$scriptDirectory = Split-Path -Parent $MyInvocation.MyCommand.Path
$resolvedEnvFile = $EnvFile
if (-not [System.IO.Path]::IsPathRooted($resolvedEnvFile)) {
    $resolvedEnvFile = Join-Path $scriptDirectory $resolvedEnvFile
}

if (-not (Test-Path -LiteralPath $resolvedEnvFile)) {
    Write-Error "Env file not found: $resolvedEnvFile"
    exit 1
}

try {
    $envValues = Read-EnvFile -Path $resolvedEnvFile

    $resolvedRepoPath = Get-ConfigValue -ParameterValue $RepoPath -EnvValues $envValues -Key "WORKSPACE_REPO_PATH" -IsRequired $true
    $resolvedSpecsPath = Get-ConfigValue -ParameterValue $SpecsPath -EnvValues $envValues -Key "PROMPTS_PATH"
    $resolvedModel = Get-ConfigValue -ParameterValue $Model -EnvValues $envValues -Key "CODEX_MODEL" -IsRequired $true
    $resolvedApiBase = Get-ConfigValue -ParameterValue $ApiBase -EnvValues $envValues -Key "OPENAI_BASE_URL" -IsRequired $true
    $resolvedGitName = Get-ConfigValue -ParameterValue $GitName -EnvValues $envValues -Key "GIT_USER_NAME" -IsRequired $true
    $resolvedGitEmail = Get-ConfigValue -ParameterValue $GitEmail -EnvValues $envValues -Key "GIT_USER_EMAIL" -IsRequired $true
    $resolvedContainerName = Get-ConfigValue -ParameterValue $ContainerName -EnvValues $envValues -Key "CONTAINER_NAME" -DefaultValue "codex-runner"
    $resolvedApprovalPolicy = Get-ConfigValue -ParameterValue $ApprovalPolicy -EnvValues $envValues -Key "CODEX_APPROVAL_POLICY" -DefaultValue "on-request"
    $resolvedSandboxMode = Get-ConfigValue -ParameterValue $SandboxMode -EnvValues $envValues -Key "CODEX_SANDBOX_MODE" -DefaultValue "workspace-write"
    $resolvedEnableNetwork = Get-ConfigValue -ParameterValue $EnableNetwork -EnvValues $envValues -Key "CODEX_ENABLE_NETWORK" -DefaultValue "true"
    $resolvedImageTag = Get-ConfigValue -ParameterValue $ImageTag -EnvValues $envValues -Key "IMAGE_TAG" -DefaultValue "codex-runner:0.5"
    $resolvedMemoryLimit = Get-ConfigValue -ParameterValue $MemoryLimit -EnvValues $envValues -Key "CONTAINER_MEMORY_LIMIT" -DefaultValue "8g"
}
catch {
    Write-Error $_.Exception.Message
    exit 1
}

if (-not (Test-Path -LiteralPath $resolvedRepoPath)) {
    Write-Error "Repo path not found: $resolvedRepoPath"
    exit 1
}

if (-not [string]::IsNullOrWhiteSpace($resolvedSpecsPath) -and -not (Test-Path -LiteralPath $resolvedSpecsPath)) {
    Write-Error "Specs path not found: $resolvedSpecsPath"
    exit 1
}

Write-Host "Building image: $resolvedImageTag" -ForegroundColor Cyan
docker build -t $resolvedImageTag .
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}

$dockerArgs = @(
    "run", "--rm", "-it",
    "--name", $resolvedContainerName,
    "--env-file", $resolvedEnvFile,
    "-v", "${resolvedRepoPath}:/workspace",
    "--memory", $resolvedMemoryLimit
)

if (-not [string]::IsNullOrWhiteSpace($resolvedSpecsPath)) {
    $dockerArgs += "-v"
    $dockerArgs += "${resolvedSpecsPath}:/prompts:ro"
}

if (-not [string]::IsNullOrWhiteSpace($GitName)) {
    $dockerArgs += "-e"
    $dockerArgs += "GIT_USER_NAME=$resolvedGitName"
}

if (-not [string]::IsNullOrWhiteSpace($GitEmail)) {
    $dockerArgs += "-e"
    $dockerArgs += "GIT_USER_EMAIL=$resolvedGitEmail"
}

if (-not [string]::IsNullOrWhiteSpace($ApiBase)) {
    $dockerArgs += "-e"
    $dockerArgs += "OPENAI_BASE_URL=$resolvedApiBase"
}

if (-not [string]::IsNullOrWhiteSpace($Model)) {
    $dockerArgs += "-e"
    $dockerArgs += "CODEX_MODEL=$resolvedModel"
}

if (-not [string]::IsNullOrWhiteSpace($ApprovalPolicy)) {
    $dockerArgs += "-e"
    $dockerArgs += "CODEX_APPROVAL_POLICY=$resolvedApprovalPolicy"
}

if (-not [string]::IsNullOrWhiteSpace($SandboxMode)) {
    $dockerArgs += "-e"
    $dockerArgs += "CODEX_SANDBOX_MODE=$resolvedSandboxMode"
}

if (-not [string]::IsNullOrWhiteSpace($EnableNetwork)) {
    $dockerArgs += "-e"
    $dockerArgs += "CODEX_ENABLE_NETWORK=$resolvedEnableNetwork"
}

$dockerArgs += $resolvedImageTag

if (-not [string]::IsNullOrWhiteSpace($Prompt)) {
    $dockerArgs += "codex"
    $dockerArgs += $Prompt
    Write-Host "Running: codex `"$Prompt`"" -ForegroundColor Green
}
else {
    Write-Host "Starting interactive shell..." -ForegroundColor Green
}

docker @dockerArgs
exit $LASTEXITCODE
