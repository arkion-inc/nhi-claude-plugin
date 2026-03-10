# aws-cli.ps1 — NHI AWS CLI dispatcher (PowerShell)
# Usage: pwsh aws-cli.ps1 <command> [args...]
#
# Commands:
#   whoami                  Show current AWS identity
#   eks list                List EKS clusters
#   eks status <cluster>    Detailed EKS cluster + node/pod status
#   rds list                List all RDS instances
#   rds status [instance]   RDS instance details
#   ecr list                List ECR repositories
#   ecr images <repo> [N]   List recent images (default last 10)
#   s3 ls [bucket]          List S3 buckets or objects
#   logs list [prefix]      List CloudWatch log groups
#   logs tail <group> [hr]  Tail log group (default 1h)
#   infra                   Full infrastructure summary
#   help                    Show this help
#
# Global flags:
#   --region REGION         Override AWS region
#   --profile PROFILE       Override AWS profile

param(
    [Parameter(Position = 0)]
    [string]$Command = "help",

    [Parameter(Position = 1, ValueFromRemainingArguments)]
    [string[]]$Rest,

    [string]$region,
    [string]$profile
)

$ErrorActionPreference = "Stop"

# Build global AWS flags
$AwsGlobal = @()
if ($region)  { $AwsGlobal += "--region",  $region }
if ($profile) { $AwsGlobal += "--profile", $profile }

function Write-Info    ($msg) { Write-Host "[aws] $msg" -ForegroundColor Cyan }
function Write-Success ($msg) { Write-Host "[aws] $msg" -ForegroundColor Green }
function Write-Warn    ($msg) { Write-Host "[aws] $msg" -ForegroundColor Yellow }
function Write-Err     ($msg) { Write-Host "[aws] $msg" -ForegroundColor Red }
function Write-Header  ($msg) { Write-Host "`n-- $msg --" -ForegroundColor White }

function Show-Help {
    Write-Host "NHI AWS CLI" -ForegroundColor White
    Write-Host ""
    Write-Host "Usage: pwsh aws-cli.ps1 <command> [args...] [-region REGION] [-profile PROFILE]"
    Write-Host ""
    Write-Host "Commands:"
    Write-Host "  whoami                  Show current AWS identity"
    Write-Host "  eks list                List EKS clusters"
    Write-Host "  eks status <cluster>    EKS cluster + node/pod status"
    Write-Host "  rds list                List all RDS instances"
    Write-Host "  rds status [instance]   RDS instance details"
    Write-Host "  ecr list                List ECR repositories"
    Write-Host "  ecr images <repo> [N]   Recent images in repo (default 10)"
    Write-Host "  s3 ls [bucket]          List buckets or objects"
    Write-Host "  logs list [prefix]      CloudWatch log groups"
    Write-Host "  logs tail <group> [hr]  Tail logs (default 1h)"
    Write-Host "  infra                   Full infrastructure summary"
    Write-Host "  help                    This help message"
}

function Invoke-Whoami {
    Write-Info "Checking AWS identity..."
    aws sts get-caller-identity @AwsGlobal --output table
}

function Invoke-EksList {
    Write-Info "Listing EKS clusters..."
    aws eks list-clusters @AwsGlobal --output table
}

function Invoke-EksStatus {
    param([Parameter(Mandatory)][string]$Cluster)

    Write-Info "EKS cluster: $Cluster"

    Write-Header "Cluster Details"
    aws eks describe-cluster --name $Cluster @AwsGlobal `
        --query 'cluster.{Name:name,Status:status,Version:version,Platform:platformVersion,Endpoint:endpoint}' `
        --output table

    Write-Header "Updating kubeconfig"
    aws eks update-kubeconfig --name $Cluster @AwsGlobal 2>&1

    Write-Header "Nodes"
    try { kubectl get nodes -o wide } catch { Write-Warn "kubectl not available or cluster not reachable" }

    Write-Header "Pods (all namespaces)"
    try { kubectl get pods -A --sort-by='.metadata.namespace' } catch { Write-Warn "kubectl not available" }

    Write-Header "Pod Status Summary"
    try {
        kubectl get pods -A --no-headers 2>$null |
            ForEach-Object { ($_ -split '\s+')[3] } |
            Group-Object | Sort-Object Count -Descending |
            Format-Table Count, Name -AutoSize
    } catch {}
}

function Invoke-RdsList {
    Write-Info "Listing RDS instances..."
    aws rds describe-db-instances @AwsGlobal `
        --query 'DBInstances[*].{ID:DBInstanceIdentifier,Status:DBInstanceStatus,Engine:Engine,Version:EngineVersion,Class:DBInstanceClass,Endpoint:Endpoint.Address,Port:Endpoint.Port}' `
        --output table
}

function Invoke-RdsStatus {
    param([string]$Instance)

    if ($Instance) {
        Write-Info "RDS instance: $Instance"
        aws rds describe-db-instances @AwsGlobal `
            --db-instance-identifier $Instance `
            --query 'DBInstances[0].{ID:DBInstanceIdentifier,Status:DBInstanceStatus,Engine:Engine,Version:EngineVersion,Class:DBInstanceClass,Storage:AllocatedStorage,Endpoint:Endpoint.Address,Port:Endpoint.Port,AZ:AvailabilityZone,MultiAZ:MultiAZ}' `
            --output table
    } else {
        Invoke-RdsList
    }

    Write-Header "Aurora Clusters"
    try {
        aws rds describe-db-clusters @AwsGlobal `
            --query 'DBClusters[*].{ID:DBClusterIdentifier,Status:Status,Engine:Engine,Endpoint:Endpoint}' `
            --output table
    } catch { Write-Host "(none)" }
}

function Invoke-EcrList {
    Write-Info "Listing ECR repositories..."
    aws ecr describe-repositories @AwsGlobal `
        --query 'repositories[*].{Name:repositoryName,URI:repositoryUri,ScanOnPush:imageScanningConfiguration.scanOnPush}' `
        --output table
}

function Invoke-EcrImages {
    param(
        [Parameter(Mandatory)][string]$Repo,
        [int]$Limit = 10
    )

    Write-Info "Recent images in $Repo (last $Limit)..."
    aws ecr describe-images @AwsGlobal `
        --repository-name $Repo `
        --query "reverse(sort_by(imageDetails, &imagePushedAt))[:${Limit}].{Tags:join(',',imageTags||['<untagged>']),Pushed:imagePushedAt,Size:imageSizeInBytes}" `
        --output table
}

function Invoke-S3Ls {
    param([string]$Bucket)

    if ($Bucket) {
        Write-Info "Listing objects in s3://$Bucket/"
        aws s3 ls "s3://$Bucket/" @AwsGlobal
    } else {
        Write-Info "Listing S3 buckets..."
        aws s3 ls @AwsGlobal
    }
}

function Invoke-LogsList {
    param([string]$Prefix = "/ecs/nhi")

    Write-Info "Log groups matching: $Prefix"
    aws logs describe-log-groups @AwsGlobal `
        --log-group-name-prefix $Prefix `
        --query 'logGroups[*].{Name:logGroupName,StoredBytes:storedBytes,Retention:retentionInDays}' `
        --output table
}

function Invoke-LogsTail {
    param(
        [Parameter(Mandatory)][string]$Group,
        [int]$Hours = 1
    )

    Write-Info "Tailing $Group (last ${Hours}h)..."
    try {
        aws logs tail $Group @AwsGlobal --since "${Hours}h" --follow
    } catch {
        $startTime = [long]([DateTimeOffset]::UtcNow.AddHours(-$Hours).ToUnixTimeMilliseconds())
        aws logs filter-log-events @AwsGlobal `
            --log-group-name $Group `
            --start-time $startTime `
            --query 'events[*].message' --output text |
            Select-Object -Last 100
    }
}

function Invoke-Infra {
    Write-Host "=== NHI Infrastructure Summary ===" -ForegroundColor White
    Write-Host "Date: $((Get-Date).ToUniversalTime().ToString('yyyy-MM-dd HH:mm:ss')) UTC"
    Write-Host ""

    Write-Header "Identity"
    try { aws sts get-caller-identity @AwsGlobal --output table } catch { Write-Host "(error)" }
    Write-Host ""

    Write-Header "EKS Clusters"
    try { aws eks list-clusters @AwsGlobal --output table } catch { Write-Host "(none)" }
    Write-Host ""

    Write-Header "RDS Instances"
    try {
        aws rds describe-db-instances @AwsGlobal `
            --query 'DBInstances[*].{ID:DBInstanceIdentifier,Status:DBInstanceStatus,Engine:Engine,Class:DBInstanceClass,Endpoint:Endpoint.Address}' `
            --output table
    } catch { Write-Host "(none)" }
    Write-Host ""

    Write-Header "ECR Repositories"
    try {
        aws ecr describe-repositories @AwsGlobal `
            --query 'repositories[*].{Name:repositoryName,URI:repositoryUri}' `
            --output table
    } catch { Write-Host "(none)" }
    Write-Host ""

    Write-Header "S3 Buckets"
    try { aws s3 ls @AwsGlobal } catch { Write-Host "(none)" }
    Write-Host ""

    Write-Header "CloudWatch Log Groups (/ecs/nhi)"
    try {
        aws logs describe-log-groups @AwsGlobal `
            --log-group-name-prefix /ecs/nhi `
            --query 'logGroups[*].{Name:logGroupName,Retention:retentionInDays}' `
            --output table
    } catch { Write-Host "(none)" }
    Write-Host ""

    Write-Success "Summary complete."
}

# ── Dispatch ─────────────────────────────────────────────────────────────────

switch ($Command) {
    "whoami" { Invoke-Whoami }
    "eks" {
        $Sub = if ($Rest.Count -gt 0) { $Rest[0] } else { "list" }
        $SubArgs = if ($Rest.Count -gt 1) { $Rest[1..($Rest.Count-1)] } else { @() }
        switch ($Sub) {
            "list"   { Invoke-EksList }
            "status" { Invoke-EksStatus -Cluster $SubArgs[0] }
            default  { Write-Err "Unknown: eks $Sub"; Show-Help }
        }
    }
    "rds" {
        $Sub = if ($Rest.Count -gt 0) { $Rest[0] } else { "list" }
        $SubArgs = if ($Rest.Count -gt 1) { $Rest[1..($Rest.Count-1)] } else { @() }
        switch ($Sub) {
            "list"   { Invoke-RdsList }
            "status" { Invoke-RdsStatus -Instance ($SubArgs[0]) }
            default  { Write-Err "Unknown: rds $Sub"; Show-Help }
        }
    }
    "ecr" {
        $Sub = if ($Rest.Count -gt 0) { $Rest[0] } else { "list" }
        $SubArgs = if ($Rest.Count -gt 1) { $Rest[1..($Rest.Count-1)] } else { @() }
        switch ($Sub) {
            "list"   { Invoke-EcrList }
            "images" {
                $limit = if ($SubArgs.Count -gt 1) { [int]$SubArgs[1] } else { 10 }
                Invoke-EcrImages -Repo $SubArgs[0] -Limit $limit
            }
            default  { Write-Err "Unknown: ecr $Sub"; Show-Help }
        }
    }
    "s3" {
        $Sub = if ($Rest.Count -gt 0) { $Rest[0] } else { "ls" }
        $SubArgs = if ($Rest.Count -gt 1) { $Rest[1..($Rest.Count-1)] } else { @() }
        switch ($Sub) {
            "ls"    { Invoke-S3Ls -Bucket ($SubArgs[0]) }
            default { Invoke-S3Ls -Bucket $Sub }
        }
    }
    "logs" {
        $Sub = if ($Rest.Count -gt 0) { $Rest[0] } else { "list" }
        $SubArgs = if ($Rest.Count -gt 1) { $Rest[1..($Rest.Count-1)] } else { @() }
        switch ($Sub) {
            "list" { Invoke-LogsList -Prefix $(if ($SubArgs[0]) { $SubArgs[0] } else { "/ecs/nhi" }) }
            "tail" {
                $hours = if ($SubArgs.Count -gt 1) { [int]$SubArgs[1] } else { 1 }
                Invoke-LogsTail -Group $SubArgs[0] -Hours $hours
            }
            default { Write-Err "Unknown: logs $Sub"; Show-Help }
        }
    }
    "infra"  { Invoke-Infra }
    { $_ -in "help", "-h", "--help" } { Show-Help }
    default  { Write-Err "Unknown command: $Command"; Show-Help }
}
