# Inception-of-Things (IoT)

## Project Overview

Inception-of-Things (IoT) is a System Administration and DevOps project aimed at introducing lightweight Kubernetes environments, container orchestration, and Continuous Delivery (GitOps).

The project is structured into four distinct parts, progressing from virtualized multi-node K3s clusters using Vagrant to containerized K3d clusters with Argo CD and self-hosted GitLab integration.

---

## Directory Structure

```text
.
├── iot.pdf              # Official subject specification document
├── p1/                  # Part 1: K3s and Vagrant (Multi-node setup)
│   └── Vagrantfile      # Automated provisioning for Server and Worker nodes
├── p2/                  # Part 2: K3s and Host-Based Ingress Routing
│   ├── Vagrantfile      # Single-node K3s Vagrant configuration
│   └── confs/           # Kubernetes manifests
│       ├── app.yml      # Deployments and Services for App1, App2, App3
│       └── ingress.yml  # Traefik Ingress routing configuration
├── p3/                  # Part 3: K3d and GitOps with Argo CD
│   ├── scripts/
│   │   ├── main.sh           # Entry point: runs the whole setup
│   │   ├── constants.sh      # Cluster name, namespaces, ports, colors
│   │   ├── display.sh        # Logging helpers and final summary
│   │   ├── installation.sh   # Installs Docker, K3d, kubectl; checks Docker access
│   │   └── setup.sh          # Cluster, Argo CD, app deployment, port-forwarding
│   ├── confs/
│   │   └── application.yaml  # Argo CD Application manifest
│   └── app/             # Application Kubernetes resources
│       ├── deployment.yaml   # Deployment manifest for wil42/playground app
│       └── service.yaml      # Service manifest for app access
└── bonus/               # Bonus: Self-Hosted GitLab with Argo CD
    ├── confs/           # GitLab values, Argo CD app, and version manifests
    ├── app/             # Target application manifests
    └── scripts/
        ├── setup.sh     # Comprehensive cluster, Helm, GitLab, and Argo CD installer
        └── switch.sh    # Script to switch application versions (v1/v2) in GitLab
```

---

## Part 1: K3s and Vagrant

### Description
Part 1 sets up a multi-node Kubernetes cluster using K3s inside VirtualBox virtual machines managed by Vagrant.

### Specifications
* **Operating System**: Debian Bookworm (64-bit).
* **Hardware Allocation**: 1 CPU, 1024 MB RAM per node.
* **Network Interface**: Dedicated private network on `eth1`.
* **Node 1 (`yzioualS`)**: Server / Controller node with fixed IP `192.168.56.110`.
* **Node 2 (`yzioualSW`)**: Worker / Agent node with fixed IP `192.168.56.111`.

### Implementation Details
* **Server Provisioning**: Installs K3s in controller mode bound to `192.168.56.110` over `eth1`. Copies the cluster join token (`/var/lib/rancher/k3s/server/node-token`) to the shared `/vagrant` folder.
* **Worker Provisioning**: Waits for `/vagrant/node-token` and installs K3s in agent mode, connecting to `https://192.168.56.110:6443`.
* **Authentication**: Passwordless SSH configured across machines.

### Commands to Run
```bash
cd p1
vagrant up
```

### Verification
Connect to the server node via SSH and verify cluster status:
```bash
vagrant ssh yzioualS
sudo kubectl get nodes -o wide
```
Expected output shows both `yzioualS` and `yzioualSW` in `Ready` state.

---

## Part 2: K3s and Three Simple Applications

### Description
Part 2 expands K3s usage to deploy three distinct web application deployments behind a single Traefik Ingress controller on a single virtual machine (`waiziS` at `192.168.56.110`).

### Infrastructure & Application Architecture
1. **App 1 (`app1`)**:
   * Replica count: 1
   * Image: `paulbouwer/hello-kubernetes:1.10`
   * Routing Host: `app1.com`
2. **App 2 (`app2`)**:
   * Replica count: 3 (demonstrating pod scaling)
   * Image: `paulbouwer/hello-kubernetes:1.10`
   * Routing Host: `app2.com`
3. **App 3 (`app3`)**:
   * Replica count: 1
   * Image: `paulbouwer/hello-kubernetes:1.10`
   * Purpose: Serves as the default fallback backend for unmatched host headers.

### Ingress Configuration
The `p2/confs/ingress.yml` file configures Traefik annotations and rules:
* Requests with `Host: app1.com` map to `app1-service:80`.
* Requests with `Host: app2.com` map to `app2-service:80`.
* All unmapped requests route to `defaultBackend: app3-service:80`.

### Commands to Run
```bash
cd p2
vagrant up
```
Vagrant automatically applies all manifests in `/vagrant/confs` upon initial boot.

### Verification
Inside the virtual machine or on the host (with `/etc/hosts` mapped):
```bash
# Host routing test for App 1
curl -H "Host: app1.com" http://192.168.56.110

# Host routing test for App 2
curl -H "Host: app2.com" http://192.168.56.110

# Default backend test (unmatched host)
curl http://192.168.56.110
```

---

## Part 3: K3d and Argo CD

### Description
Part 3 transitions from heavy Virtual Machines to lightweight containerized Kubernetes clusters using K3d (K3s in Docker). It introduces GitOps Continuous Delivery using Argo CD.

### Cluster & Namespace Structure
* **Cluster Name**: `iot-cluster` (1 server node, 2 agent nodes).
* **Namespaces**:
  * `argocd`: Dedicated namespace for Argo CD controllers and UI.
  * `dev`: Namespace where the application is automatically deployed.

### Setup Script Flow (`p3/scripts/main.sh`)
1. Installs system dependencies: Docker, K3d, and `kubectl` (skips any that are already installed).
2. Checks that the Docker daemon is running and that the current user can use it. On a fresh Docker install the script stops here: run `newgrp docker` (or log out and back in), then run it again.
3. Creates the K3d cluster with load balancer port mappings (`80:80`, `443:443`) and switches `kubectl` to its context.
4. Creates the required namespaces (`argocd` and `dev`).
5. Installs Argo CD from the official manifests and waits for it to be ready.
6. Retrieves and displays the initial Argo CD admin password.
7. Applies the Argo CD Application manifest (`p3/confs/application.yaml`).
8. Waits for Argo CD to sync the app into `dev` and for the pod to be ready.
9. Starts port-forwarding for the Argo CD web UI (`https://localhost:8080`) and the application (`http://localhost:8888`).

The script can be run again safely: existing tools, cluster, namespaces and Argo CD are reused, and old port-forwards are replaced.

### Application Deployment & GitOps Synchronization
* **App Repository**: Argo CD monitors the public GitHub repository `https://github.com/yzioual/rtijani.git` (branch `main`, path `p3/app`).
* **Manifests**: `p3/app/deployment.yaml` and `p3/app/service.yaml`.
* **Docker Image**: Wil's pre-made application from Docker Hub, `wil42/playground:v1` or `wil42/playground:v2`.
* **Automated Sync Policy**:
  * `prune: true`: Automatically deletes resources removed from Git.
  * `selfHeal: true`: Reverts manual cluster changes to match Git state.

### Commands to Run
```bash
bash p3/scripts/main.sh
```
The script locates its files relative to itself, so it can be run from any directory.

### Verification
```bash
kubectl get ns                      # argocd and dev exist
kubectl get pods -n argocd          # Argo CD components are Running
kubectl get pods -n dev             # playground pod is Running
curl http://localhost:8888/         # {"status":"ok","message":"v1"}
```
Argo CD UI: `https://localhost:8080`, user `admin`, password printed by the script.

### Testing Version Updates
1. Check the current version:
   ```bash
   curl http://localhost:8888/       # {"status":"ok","message":"v1"}
   ```
2. Switch the image tag and labels from `v1` to `v2` in the GitHub repository:
   ```bash
   sed -i 's/version: v1/version: v2/; s|wil42/playground:v1|wil42/playground:v2|' p3/app/deployment.yaml
   git commit -am "p3: switch app to v2" && git push
   ```
3. Argo CD detects the change (polling every ~3 minutes, or click **Refresh** in the UI), syncs the cluster, and replaces the pod:
   ```bash
   kubectl get pods -n dev --show-labels -w
   ```
4. The rollout replaces the pod, which ends the old port-forward. Start it again and verify:
   ```bash
   kubectl port-forward -n dev svc/playground 8888:8888 >/dev/null 2>&1 &
   curl http://localhost:8888/       # {"status":"ok","message":"v2"}
   ```

---

## Bonus Part: Self-Hosted GitLab Integration

### Description
The bonus section replaces external GitHub dependency with a fully self-hosted GitLab instance running inside the K3d Kubernetes cluster. Argo CD synchronizes application deployments directly from the local GitLab repository.

### Cluster Architecture
* **Cluster Name**: `iot-bonus` (1 server node, 2 agent nodes).
* **Namespaces**:
  * `argocd`: Argo CD deployment.
  * `dev`: Target application environment.
  * `gitlab`: Local GitLab deployment.

### Setup Script Flow (`bonus/scripts/setup.sh`)
1. Installs Docker, K3d, `kubectl`, and Helm.
2. Spins up the `iot-bonus` K3d cluster with port forwarding.
3. Installs GitLab using Helm / Kubernetes resources in the `gitlab` namespace.
4. Deploys Argo CD in the `argocd` namespace and links it to the local GitLab repo.
5. Provisions application resources in `dev`.

### Version Switch Helper (`bonus/scripts/switch.sh`)
The `switch.sh` script automates local version updates:
```bash
cd bonus/scripts
bash switch.sh v1   # Deploys v1 manifest to local GitLab and triggers Argo CD sync
bash switch.sh v2   # Deploys v2 manifest to local GitLab and triggers Argo CD sync
```

---

## Requirements & Prerequisites

To execute and evaluate this project, the following software must be available on the host system:

* **Virtualization**: VirtualBox
* **VM Management**: Vagrant
* **Containers**: Docker Engine
* **Kubernetes Tools**: K3d, kubectl, Helm
* **Utilities**: curl, git, bash

---

## Author

* **Login**: `yzioual` / `waizi`
* **School**: 42 School
