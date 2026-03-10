#!/usr/bin/env bash
# aws-cli.sh — NHI AWS CLI dispatcher
# Usage: bash aws-cli.sh <command> [args...]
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

set -euo pipefail

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
CYAN='\033[0;36m'; BOLD='\033[1m'; RESET='\033[0m'

info()    { echo -e "${CYAN}[aws]${RESET} $*"; }
success() { echo -e "${GREEN}[aws]${RESET} $*"; }
warn()    { echo -e "${YELLOW}[aws]${RESET} $*"; }
err()     { echo -e "${RED}[aws]${RESET} $*" >&2; }

# Parse global flags
REGION_FLAG=""
PROFILE_FLAG=""
ARGS=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --region)  REGION_FLAG="--region $2"; shift 2 ;;
    --profile) PROFILE_FLAG="--profile $2"; shift 2 ;;
    *) ARGS+=("$1"); shift ;;
  esac
done
set -- "${ARGS[@]:-}"

AWS_GLOBAL="$REGION_FLAG $PROFILE_FLAG"
CMD="${1:-help}"
shift 2>/dev/null || true

show_help() {
  echo -e "${BOLD}NHI AWS CLI${RESET}"
  echo ""
  echo "Usage: bash aws-cli.sh <command> [args...] [--region REGION] [--profile PROFILE]"
  echo ""
  echo "Commands:"
  echo "  whoami                  Show current AWS identity"
  echo "  eks list                List EKS clusters"
  echo "  eks status <cluster>    EKS cluster + node/pod status"
  echo "  rds list                List all RDS instances"
  echo "  rds status [instance]   RDS instance details"
  echo "  ecr list                List ECR repositories"
  echo "  ecr images <repo> [N]   Recent images in repo (default 10)"
  echo "  s3 ls [bucket]          List buckets or objects"
  echo "  logs list [prefix]      CloudWatch log groups"
  echo "  logs tail <group> [hr]  Tail logs (default 1h)"
  echo "  infra                   Full infrastructure summary"
  echo "  help                    This help message"
}

cmd_whoami() {
  info "Checking AWS identity..."
  aws sts get-caller-identity $AWS_GLOBAL --output table
}

cmd_eks_list() {
  info "Listing EKS clusters..."
  aws eks list-clusters $AWS_GLOBAL --output table
}

cmd_eks_status() {
  local cluster="${1:?Usage: eks status <cluster-name>}"
  info "EKS cluster: $cluster"

  echo -e "\n${BOLD}-- Cluster Details --${RESET}"
  aws eks describe-cluster --name "$cluster" $AWS_GLOBAL \
    --query 'cluster.{Name:name,Status:status,Version:version,Platform:platformVersion,Endpoint:endpoint}' \
    --output table

  echo -e "\n${BOLD}-- Updating kubeconfig --${RESET}"
  aws eks update-kubeconfig --name "$cluster" $AWS_GLOBAL 2>&1

  echo -e "\n${BOLD}-- Nodes --${RESET}"
  kubectl get nodes -o wide 2>&1 || warn "kubectl not available or cluster not reachable"

  echo -e "\n${BOLD}-- Pods (all namespaces) --${RESET}"
  kubectl get pods -A --sort-by='.metadata.namespace' 2>&1 || warn "kubectl not available"

  echo -e "\n${BOLD}-- Pod Status Summary --${RESET}"
  kubectl get pods -A --no-headers 2>/dev/null \
    | awk '{print $4}' | sort | uniq -c | sort -rn || true
}

cmd_rds_list() {
  info "Listing RDS instances..."
  aws rds describe-db-instances $AWS_GLOBAL \
    --query 'DBInstances[*].{ID:DBInstanceIdentifier,Status:DBInstanceStatus,Engine:Engine,Version:EngineVersion,Class:DBInstanceClass,Endpoint:Endpoint.Address,Port:Endpoint.Port}' \
    --output table
}

cmd_rds_status() {
  local instance="${1:-}"
  if [[ -n "$instance" ]]; then
    info "RDS instance: $instance"
    aws rds describe-db-instances $AWS_GLOBAL \
      --db-instance-identifier "$instance" \
      --query 'DBInstances[0].{ID:DBInstanceIdentifier,Status:DBInstanceStatus,Engine:Engine,Version:EngineVersion,Class:DBInstanceClass,Storage:AllocatedStorage,Endpoint:Endpoint.Address,Port:Endpoint.Port,AZ:AvailabilityZone,MultiAZ:MultiAZ}' \
      --output table
  else
    cmd_rds_list
  fi

  echo -e "\n${BOLD}-- Aurora Clusters --${RESET}"
  aws rds describe-db-clusters $AWS_GLOBAL \
    --query 'DBClusters[*].{ID:DBClusterIdentifier,Status:Status,Engine:Engine,Endpoint:Endpoint}' \
    --output table 2>&1 || echo "(none)"
}

cmd_ecr_list() {
  info "Listing ECR repositories..."
  aws ecr describe-repositories $AWS_GLOBAL \
    --query 'repositories[*].{Name:repositoryName,URI:repositoryUri,ScanOnPush:imageScanningConfiguration.scanOnPush}' \
    --output table
}

cmd_ecr_images() {
  local repo="${1:?Usage: ecr images <repo-name> [limit]}"
  local limit="${2:-10}"
  info "Recent images in $repo (last $limit)..."
  aws ecr describe-images $AWS_GLOBAL \
    --repository-name "$repo" \
    --query "reverse(sort_by(imageDetails, &imagePushedAt))[:${limit}].{Tags:join(',',imageTags||['<untagged>']),Pushed:imagePushedAt,Size:imageSizeInBytes}" \
    --output table
}

cmd_s3_ls() {
  local bucket="${1:-}"
  if [[ -n "$bucket" ]]; then
    info "Listing objects in s3://$bucket/"
    aws s3 ls "s3://$bucket/" $AWS_GLOBAL
  else
    info "Listing S3 buckets..."
    aws s3 ls $AWS_GLOBAL
  fi
}

cmd_logs_list() {
  local prefix="${1:-/ecs/nhi}"
  info "Log groups matching: $prefix"
  aws logs describe-log-groups $AWS_GLOBAL \
    --log-group-name-prefix "$prefix" \
    --query 'logGroups[*].{Name:logGroupName,StoredBytes:storedBytes,Retention:retentionInDays}' \
    --output table
}

cmd_logs_tail() {
  local group="${1:?Usage: logs tail <log-group> [hours]}"
  local hours="${2:-1}"
  info "Tailing $group (last ${hours}h)..."
  aws logs tail "$group" $AWS_GLOBAL --since "${hours}h" --follow 2>&1 || \
    aws logs filter-log-events $AWS_GLOBAL \
      --log-group-name "$group" \
      --start-time "$(( $(date +%s) - hours * 3600 ))000" \
      --query 'events[*].message' --output text | tail -100
}

cmd_infra() {
  echo -e "${BOLD}=== NHI Infrastructure Summary ===${RESET}"
  echo "Date: $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
  echo ""

  echo -e "${BOLD}-- Identity --${RESET}"
  aws sts get-caller-identity $AWS_GLOBAL --output table 2>&1
  echo ""

  echo -e "${BOLD}-- EKS Clusters --${RESET}"
  aws eks list-clusters $AWS_GLOBAL --output table 2>&1 || echo "(none)"
  echo ""

  echo -e "${BOLD}-- RDS Instances --${RESET}"
  aws rds describe-db-instances $AWS_GLOBAL \
    --query 'DBInstances[*].{ID:DBInstanceIdentifier,Status:DBInstanceStatus,Engine:Engine,Class:DBInstanceClass,Endpoint:Endpoint.Address}' \
    --output table 2>&1 || echo "(none)"
  echo ""

  echo -e "${BOLD}-- ECR Repositories --${RESET}"
  aws ecr describe-repositories $AWS_GLOBAL \
    --query 'repositories[*].{Name:repositoryName,URI:repositoryUri}' \
    --output table 2>&1 || echo "(none)"
  echo ""

  echo -e "${BOLD}-- S3 Buckets --${RESET}"
  aws s3 ls $AWS_GLOBAL 2>&1 || echo "(none)"
  echo ""

  echo -e "${BOLD}-- CloudWatch Log Groups (/ecs/nhi) --${RESET}"
  aws logs describe-log-groups $AWS_GLOBAL \
    --log-group-name-prefix /ecs/nhi \
    --query 'logGroups[*].{Name:logGroupName,Retention:retentionInDays}' \
    --output table 2>&1 || echo "(none)"
  echo ""

  success "Summary complete."
}

# ── Dispatch ─────────────────────────────────────────────────────────────────

case "$CMD" in
  whoami)  cmd_whoami ;;
  eks)
    SUB="${1:-list}"; shift 2>/dev/null || true
    case "$SUB" in
      list)   cmd_eks_list ;;
      status) cmd_eks_status "$@" ;;
      *)      err "Unknown: eks $SUB"; show_help; exit 1 ;;
    esac ;;
  rds)
    SUB="${1:-list}"; shift 2>/dev/null || true
    case "$SUB" in
      list)   cmd_rds_list ;;
      status) cmd_rds_status "$@" ;;
      *)      err "Unknown: rds $SUB"; show_help; exit 1 ;;
    esac ;;
  ecr)
    SUB="${1:-list}"; shift 2>/dev/null || true
    case "$SUB" in
      list)   cmd_ecr_list ;;
      images) cmd_ecr_images "$@" ;;
      *)      err "Unknown: ecr $SUB"; show_help; exit 1 ;;
    esac ;;
  s3)
    SUB="${1:-ls}"; shift 2>/dev/null || true
    case "$SUB" in
      ls)  cmd_s3_ls "$@" ;;
      *)   cmd_s3_ls "$SUB" "$@" ;;
    esac ;;
  logs)
    SUB="${1:-list}"; shift 2>/dev/null || true
    case "$SUB" in
      list) cmd_logs_list "$@" ;;
      tail) cmd_logs_tail "$@" ;;
      *)    err "Unknown: logs $SUB"; show_help; exit 1 ;;
    esac ;;
  infra)   cmd_infra ;;
  help|-h|--help) show_help ;;
  *) err "Unknown command: $CMD"; show_help; exit 1 ;;
esac
