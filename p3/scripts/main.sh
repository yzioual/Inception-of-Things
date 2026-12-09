#! /bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

source "$SCRIPT_DIR/installation.sh"
source "$SCRIPT_DIR/setup.sh"

main() {
	# Install docker, k3d, and kubectl
	install_tools
	log_info "All necessary tools were installed and ran successfully."

	# Create a k3d cluster and set up kubectl
	setup_k3d_and_kubectl
	log_info "Created k3d cluster, set up kubectl"

	# Write the NS, setup ArgoCD
	setup_argo_cd
	log_info "ArgoCD setup is finished, and now are verifying deployment"

	log_info "Setup completed successfully!"
	log_info "Access Argo CD UI at: https://localhost:$ARGOCD_PORT_LOCAL"
	log_info "Username: admin"
	log_info "Run 'kubectl logs -f -n $ARGOCD_NS -l app.kubernetes.io/part-of=argocd' to see logs"
}

main
