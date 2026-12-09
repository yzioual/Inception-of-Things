#! /bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

source "$SCRIPT_DIR/installation.sh"
source "$SCRIPT_DIR/setup.sh"

main() {
	# Install docker, k3d, and kubectl
	install_tools
	log_info "All necessary tools were installed and ran successfully."

	# Creaet a k3d cluster and setup the kubectl
	setup_k3d_and_kubectl
	log_info "Created k3d cluster, set up kubectl, and created namespaces"
}

main
