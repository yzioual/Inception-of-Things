#! /bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/constants.sh"

create_k3d_cluster() {
	if k3d cluster list | grep -q "$CLUSTER_NAME"; then
		log_info "Cluster '$CLUSTER_NAME' already exists"
		return 0
	fi

	log_info "Creating K3d cluster: $CLUSTER_NAME"
	k3d cluster create "$CLUSTER_NAME" \
		--agents 2 \
		--servers 1 \
		--wait \
		--port "80:80@loadbalancer" \
		--port "443:443@loadbalancer"

	log_info "K3d cluster created successfully"
}

setup_kubeconfig() {
	: "${CLUSTER_NAME:?CLUSTER_NAME must be set}"
	local context="k3d-${CLUSTER_NAME}"

	log_info "Setting up kubeconfig..."

	if ! kubectl config get-contexts -o name | grep -Fxq "$context"; then
		log_warn "Context ${context} not found, fetching it from k3d..."
		k3d kubeconfig merge "$CLUSTER_NAME" \
			--kubeconfig-merge-default \
			--kubeconfig-switch-context || return 1
	fi

	kubectl config use-context "$context" || return 1
	log_info "Using context: ${context}"
}

setup_k3d_and_kubectl() {
	create_k3d_cluster
	setup_kubeconfig
}
