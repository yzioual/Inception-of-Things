# shellcheck disable=SC2034
# shellcheck shell=bash

# K3d related
CLUSTER_NAME="iot-cluster"

# ArgoCD related
DEV_NS="dev"
ARGOCD_NS="argocd"
ARGOCD_PORT="443"
ARGOCD_PORT_LOCAL="8080"

# Playground app related
APP_PORT="8888"

# Colors and stuff
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'
