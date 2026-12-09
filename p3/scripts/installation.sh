#! /bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/display.sh"

get_target_user() {
	echo "${SUDO_USER:-$(id -un)}"
}

install_docker() {
	local distro
	distro="$(. /etc/os-release && echo "$ID")"
	local SUDO='sudo'

	local target_user
	target_user="$(get_target_user)"

	if command_exists docker; then
		log_info "Docker is already installed: $(docker --version)"
		return 0
	fi

	if ! command_exists curl; then
		log_info "curl not found, installing..."

		case "$distro" in
		ubuntu | debian)
			$SUDO apt-get update
			$SUDO apt-get install -y curl
			;;
		*)
			echo "Error: please install curl manually." >&2
			exit 1
			;;
		esac
	fi

	log_info "Installing Docker..."
	curl -fsSL https://get.docker.com -o get-docker.sh
	sudo bash get-docker.sh
	rm get-docker.sh

	log_info "Adding ${target_user} to docker group..."
	sudo usermod -aG docker "$target_user"
	log_info "Docker was installed successfully. You can run 'docker --version' to check."
	log_info "Log out and back in (or run 'newgrp docker') to use docker without sudo."
}

install_k3d() {
	if command_exists k3d; then
		log_info "K3d is already installed: $(k3d version)"
		return 0
	fi

	log_info "Installing K3d..."
	curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash

	log_info "K3d installed successfully"
}

get_arch() {
	case "$(uname -m)" in
	x86_64 | amd64) echo "amd64" ;;
	aarch64 | arm64) echo "arm64" ;;
	*)
		echo "Unsupported architecture: $(uname -m)" >&2
		return 1
		;;
	esac
}

install_kubectl() {
	local SUDO='sudo'

	if command_exists kubectl; then
		log_info "kubectl is already installed: $(kubectl version --client 2>/dev/null | head -n1)"
		return 0
	fi

	local arch version tmpdir
	arch="$(get_arch)" || return 1
	version="$(curl -fsSL https://dl.k8s.io/release/stable.txt)" || return 1
	tmpdir="$(mktemp -d)"

	log_info "Installing kubectl ${version} (${arch})..."
	curl -fsSL -o "${tmpdir}/kubectl" \
		"https://dl.k8s.io/release/${version}/bin/linux/${arch}/kubectl"
	$SUDO install -m 0755 "${tmpdir}/kubectl" /usr/local/bin/kubectl
	rm -rf "$tmpdir"

	log_info "kubectl installed successfully"
}

verify_docker_daemon() {
	local SUDO='sudo'
	if [ "$(id -u)" -eq 0 ]; then
		SUDO=''
	fi

	if ! $SUDO docker info >/dev/null 2>&1; then
		if [ -d /run/systemd/system ]; then
			log_info "Starting Docker daemon..."
			$SUDO systemctl enable --now docker
		fi
		if ! $SUDO docker info >/dev/null 2>&1; then
			log_error "Docker daemon is not reachable"
			exit 1
		fi
	fi

	if ! docker info >/dev/null 2>&1; then
		log_error "Docker is running, but '$(id -un)' cannot access it yet."
		log_warn "This shell is not in the 'docker' group yet."
		log_warn "Run 'newgrp docker' (or log out and back in), then run this script again."
		exit 1
	fi

	log_info "Docker daemon is running and accessible"
}

install_tools() {
	install_docker
	verify_docker_daemon
	install_k3d
	install_kubectl
}
