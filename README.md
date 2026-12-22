# Homework 5.1: CI Environment Configuration (VirtualBox VMs or Docker)

**Aligned with:** Module 5 - CI/CD

## Overview

Set up and configure a modern CI environment consisting of **three components** — Jenkins, SonarQube (with PostgreSQL), and Nexus Repository Manager.

Each component may be deployed in one of two ways, and **you choose the deployment track**:

| Track | Description |
|---|---|
| **Track A — VirtualBox** | Each component runs on its own dedicated virtual machine created in Oracle VirtualBox. Services inside the VM run as Docker containers managed by Docker Compose. |
| **Track B — Docker** | All components run as Docker containers on a single Docker host (your workstation or one VM), isolated in separate Compose projects and dedicated Docker networks. |

A **mixed setup is also allowed** (for example, SonarQube on a dedicated VM because of its memory requirements, Jenkins and Nexus on a shared Docker host) — as long as the isolation, persistence, and integration requirements are met and the chosen layout is documented.

An **nginx-based reverse proxy with host-based request routing** is provided as an **optional task** at the end of this assignment. Without it, services are accessed directly by `IP:port`; with it, they are accessed by friendly hostnames through a single entry point.

**Duration:** 10-12 hours (optional reverse proxy task: +2-3 hours)

## Architecture Overview

### Track A — VirtualBox virtual machines

```
Host machine (your workstation)
    │  Host-only network: 192.168.56.0/24
    ▼
┌──────────────┐ ┌──────────────┐ ┌──────────────┐
│ jenkins-vm   │ │ sonarqube-vm │ │ nexus-vm     │
│ 192.168.56.10│ │ 192.168.56.11│ │ 192.168.56.12│
│ 2 vCPU / 4GB │ │ 2 vCPU / 8GB │ │ 2 vCPU / 4GB │
│ 30 GB disk   │ │ 30 GB disk   │ │ 50 GB disk   │
│              │ │              │ │              │
│ Jenkins:8080 │ │ SonarQube:9k │ │ Nexus:8081   │
│ (Docker)     │ │ PostgreSQL   │ │ (Docker)     │
│              │ │ (Docker)     │ │              │
└──────────────┘ └──────────────┘ └──────────────┘

Access from the host machine:
  http://192.168.56.10:8080   → Jenkins
  http://192.168.56.11:9000   → SonarQube
  http://192.168.56.12:8081   → Nexus

Inter-VM communication (host-only network):
  jenkins-vm ──► sonarqube-vm:9000
  jenkins-vm ──► nexus-vm:8081
```

### Track B — Docker containers

```
Docker host (workstation or a single VM)
    │
    ▼
┌─────────────────────────────────────────────────┐
│                  Docker Engine                   │
│                                                  │
│  ┌────────────┐ ┌──────────────┐ ┌────────────┐ │
│  │ jenkins    │ │ sonarqube    │ │ nexus      │ │
│  │ :8080      │ │ :9000        │ │ :8081      │ │
│  │            │ │      +       │ │            │ │
│  │            │ │ postgres     │ │            │ │
│  └─────┬──────┘ └──────┬───────┘ └─────┬──────┘ │
│        │               │               │        │
│   jenkins-net    sonarqube-net     nexus-net    │
│        └───────────────┴───────────────┘        │
│                    ci-net                        │
│         (shared network for integrations)        │
└─────────────────────────────────────────────────┘

Access from the host machine:
  http://localhost:8080   → Jenkins
  http://localhost:9000   → SonarQube
  http://localhost:8081   → Nexus

Inter-container communication (ci-net, by container name):
  jenkins ──► sonarqube:9000
  jenkins ──► nexus:8081
```

### Optional — nginx reverse proxy in front of the components

```
Browser
    │
    ▼
┌────────────────────────────────────────────┐
│          nginx reverse proxy               │
│  :80  → redirect to HTTPS                  │
│  :443 → host-based routing (self-signed)   │
│                                            │
│  jenkins.ci.local    → Jenkins   :8080     │
│  sonarqube.ci.local  → SonarQube :9000     │
│  nexus.ci.local      → Nexus     :8081     │
└────────────────────────────────────────────┘
```

## Prerequisites

- [ ] Completed Module 7.1 presentations (Jenkins basics, SonarQube, Nexus)
- [ ] Workstation with at least **16 GB RAM** and **60 GB free disk space** (8 GB RAM is workable only for Track B with services started one at a time)
- [ ] **Track A:** Oracle VirtualBox 7.x installed, plus a Linux ISO (Ubuntu 22.04 LTS recommended). Vagrant is optional but recommended.
- [ ] **Track B:** Docker Engine and Docker Compose installed on the host, with virtualization enabled
- [ ] Understanding of Linux system administration
- [ ] Basic knowledge of Docker and Docker Compose
- [ ] Basic knowledge of IP networking (NAT, host-only/bridged networks, port mapping, Docker networks)
- [ ] SSH client (Track A) and administrative rights to edit the local `hosts` file (optional task only)

## Learning Objectives

By completing this assignment, you will:
1. Design and deploy a multi-component CI infrastructure locally, on VirtualBox VMs and/or in Docker
2. Choose an appropriate deployment model per component and justify the choice
3. Plan and implement network isolation and controlled traffic flow between components (host-only networks / Docker networks, firewall rules, published ports)
4. Run CI services in Docker containers with persistent named volumes
5. Set up SonarQube with PostgreSQL and required OS-level prerequisites
6. Configure cross-component service integration (Jenkins ↔ SonarQube, Jenkins ↔ Nexus)
7. Configure Docker-in-Docker builds inside Jenkins
8. Verify end-to-end CI environment functionality
9. Document infrastructure and service configuration reproducibly
10. *(Optional)* Configure an nginx reverse proxy with host-based routing and TLS termination as a single entry point

## Project Context

This homework establishes a production-like CI infrastructure where each tool is isolated from the others — either at the virtual machine level or at the container/network level. The result mirrors enterprise-grade deployments and will be used in subsequent assignments for building, testing, and deploying the mock e-commerce application.

---

## Task 1: Plan the Environment and Network Layout

**Objective:** Choose the deployment track and design the network and access rules required for controlled traffic flow between components.

### Subtask 1.1: Choose the Deployment Track

**Goal:** Decide how each component will be deployed, and document the decision

**Task Description:**
- Evaluate the resources available on your workstation (CPU cores, RAM, free disk space)
- Choose one of the following:
  - **Track A — VirtualBox:** three dedicated VMs, one per component
  - **Track B — Docker:** three isolated Compose projects on one Docker host
  - **Mixed:** document exactly which component goes where and why
- Record the resource plan:

| Component | Track | Minimum resources | Storage |
|---|---|---|---|
| Jenkins | A or B | 2 vCPU / 4 GB RAM | 30 GB |
| SonarQube + PostgreSQL | A or B | 2 vCPU / 8 GB RAM (4 GB absolute minimum) | 30 GB |
| Nexus | A or B | 2 vCPU / 4 GB RAM | 50 GB (artifact storage) |

- Justify the choice in one short paragraph (resource constraints, isolation requirements, portability)

**Acceptance Criteria:**
- [ ] Deployment track chosen for every component
- [ ] Resource plan documented against the actual capacity of the workstation
- [ ] Justification of the chosen track written down

### Subtask 1.2: Plan Network Architecture

**Goal:** Plan the network layout and access rules before creating any resources

**Task Description:**

**Track A — VirtualBox:**
- Plan two network adapters per VM:
  - **Adapter 1 — NAT:** outbound internet access (package installation, Docker image pulls)
  - **Adapter 2 — Host-only:** stable static addressing for host↔VM and VM↔VM communication
- Reserve a host-only network (for example `192.168.56.0/24`) and assign static IP addresses:

| VM | Host-only IP | Published service port |
|---|---|---|
| `jenkins-vm` | `192.168.56.10` | 8080 (+ 50000 for agents) |
| `sonarqube-vm` | `192.168.56.11` | 9000 |
| `nexus-vm` | `192.168.56.12` | 8081 |

**Track B — Docker:**
- Plan four user-defined bridge networks:

| Network | Purpose |
|---|---|
| `jenkins-net` | Internal network of the Jenkins Compose project |
| `sonarqube-net` | Internal network for SonarQube ↔ PostgreSQL (PostgreSQL must NOT be reachable from outside) |
| `nexus-net` | Internal network of the Nexus Compose project |
| `ci-net` | Shared external network used only for Jenkins → SonarQube and Jenkins → Nexus integration traffic |

- Plan published ports on the Docker host: `8080`, `9000`, `8081` (and `50000` if Jenkins agents are used)
- PostgreSQL port `5432` must **not** be published to the host

**Both tracks — define the access matrix:**

| Source | Destination | Port | Purpose |
|---|---|---|---|
| Host machine / browser | Jenkins | 8080/TCP | Jenkins web UI |
| Host machine / browser | SonarQube | 9000/TCP | SonarQube web UI |
| Host machine / browser | Nexus | 8081/TCP | Nexus web UI |
| Host machine | All VMs (Track A) | 22/TCP | SSH management |
| Jenkins | SonarQube | 9000/TCP | Jenkins → SonarQube API calls |
| Jenkins | Nexus | 8081/TCP | Jenkins → Nexus artifact uploads |
| Jenkins agents | Jenkins | 50000/TCP | JNLP agent connections (optional) |
| SonarQube | PostgreSQL | 5432/TCP | Database access (internal only) |

- Everything not listed in the matrix must be denied: PostgreSQL must not be reachable from the host or from Jenkins, and no component may be exposed on an address broader than required
- Document the plan before creating any resources

**Acceptance Criteria:**
- [ ] Network layout confirmed for the chosen track (host-only subnet and static IPs, or Docker networks and published ports)
- [ ] Access matrix documented with an explicit rule per traffic flow
- [ ] PostgreSQL planned as internal-only (no published port, no direct access from Jenkins)
- [ ] Network plan documented

**Resources:**
- [VirtualBox Virtual Networking](https://www.virtualbox.org/manual/ch06.html)
- [Docker Networking Overview](https://docs.docker.com/network/)

### Subtask 1.3: Apply Host-Level Access Controls

**Goal:** Enforce the planned access matrix

**Task Description:**

**Track A — VirtualBox:**
- Create the host-only network in VirtualBox with the planned subnet and DHCP disabled (static addressing)
- On each VM, enable the host firewall (`ufw` or `firewalld`) and allow only:
  - `jenkins-vm`: 22/TCP from the host, 8080/TCP from the host-only network, 50000/TCP (optional)
  - `sonarqube-vm`: 22/TCP from the host, 9000/TCP from the host-only network
  - `nexus-vm`: 22/TCP from the host, 8081/TCP from the host-only network
- Default inbound policy: deny; default outbound policy: allow

**Track B — Docker:**
- Create the shared external network `ci-net`
- Publish only the required ports in each `docker-compose.yml`; bind them to `127.0.0.1` if the services should not be reachable from other machines on the LAN
- Keep PostgreSQL attached only to `sonarqube-net` with no `ports:` mapping

**Acceptance Criteria:**
- [ ] Host-only network created with static addressing (Track A) or `ci-net` created (Track B)
- [ ] Only the ports listed in the access matrix are reachable
- [ ] PostgreSQL is not reachable from the host machine
- [ ] Access controls verified with a port scan or `curl`/`nc` checks from the host

---

## Task 2: Provision the Infrastructure

**Objective:** Create the virtual machines or prepare the Docker host that will run the CI components

### Subtask 2.1 (Track A): Create the Jenkins VM

**Goal:** Create a dedicated VirtualBox VM for Jenkins

**Task Description:**
- Create a VM with the following configuration:
  - **Name:** `jenkins-vm`
  - **OS:** Ubuntu 22.04 LTS (or another supported Linux distribution)
  - **CPU:** 2 vCPU
  - **RAM:** 4 GB (8 GB recommended)
  - **Disk:** 30 GB, dynamically allocated
  - **Adapter 1:** NAT
  - **Adapter 2:** Host-only, static IP `192.168.56.10`
- Install the OS, create an administrative user, and enable the SSH server
- Set the hostname to `jenkins-vm`
- Verify SSH connectivity from the host machine
- Record the host-only IP address — used for inter-VM communication

> **Note:** Creating the VMs with **Vagrant** instead of the VirtualBox GUI is strongly recommended — it makes the environment reproducible and the `Vagrantfile` can be submitted as evidence.

**Acceptance Criteria:**
- [ ] `jenkins-vm` created with at least 2 vCPU / 4 GB RAM / 30 GB disk
- [ ] NAT and host-only adapters configured; static IP assigned
- [ ] SSH connectivity verified from the host
- [ ] Hostname and IP documented

### Subtask 2.2 (Track A): Create the SonarQube VM

**Goal:** Create a dedicated VirtualBox VM for SonarQube and PostgreSQL

**Task Description:**
- Create a VM with the following configuration:
  - **Name:** `sonarqube-vm`
  - **OS:** same as Jenkins (for consistency)
  - **CPU:** 2 vCPU
  - **RAM:** 8 GB (SonarQube needs at least 4 GB; 8 GB recommended)
  - **Disk:** 30 GB, dynamically allocated
  - **Adapter 1:** NAT
  - **Adapter 2:** Host-only, static IP `192.168.56.11`
- Install the OS, create an administrative user, and enable the SSH server
- Set the hostname to `sonarqube-vm`
- Verify SSH connectivity and record the host-only IP address

**Acceptance Criteria:**
- [ ] `sonarqube-vm` created with at least 2 vCPU / 4 GB RAM / 30 GB disk
- [ ] NAT and host-only adapters configured; static IP assigned
- [ ] SSH connectivity verified
- [ ] Hostname and IP documented

### Subtask 2.3 (Track A): Create the Nexus VM

**Goal:** Create a dedicated VirtualBox VM for Nexus Repository Manager

**Task Description:**
- Create a VM with the following configuration:
  - **Name:** `nexus-vm`
  - **OS:** same as the other VMs
  - **CPU:** 2 vCPU
  - **RAM:** 4 GB
  - **Disk:** 50 GB, dynamically allocated (artifact storage requires more disk space)
  - **Adapter 1:** NAT
  - **Adapter 2:** Host-only, static IP `192.168.56.12`
- Install the OS, create an administrative user, and enable the SSH server
- Set the hostname to `nexus-vm`
- Verify SSH connectivity and record the host-only IP address

**Acceptance Criteria:**
- [ ] `nexus-vm` created with at least 2 vCPU / 4 GB RAM / 50 GB disk
- [ ] NAT and host-only adapters configured; static IP assigned
- [ ] SSH connectivity verified
- [ ] Hostname and IP documented

### Subtask 2.4 (Track B): Prepare the Docker Host

**Goal:** Prepare a single Docker host that will run all three components as isolated Compose projects

**Task Description:**
- Confirm Docker Engine and Docker Compose are installed and the daemon is running
- Confirm the host has enough free RAM and disk space for all three stacks running simultaneously
- Create a project directory layout with one subdirectory per component:
  - `jenkins/`
  - `sonarqube/`
  - `nexus/`
- Create the shared external network `ci-net`
- Confirm that Docker named volumes are used for all persistent data (no bind mounts to temporary directories)

**Acceptance Criteria:**
- [ ] Docker Engine and Docker Compose verified as working
- [ ] Project directory layout created, one directory per component
- [ ] External network `ci-net` created
- [ ] Available resources confirmed as sufficient for all three stacks

**Resources:**
- [VirtualBox User Manual](https://www.virtualbox.org/manual/)
- [Vagrant Documentation](https://developer.hashicorp.com/vagrant/docs)
- [Docker Compose Networking](https://docs.docker.com/compose/networking/)

---

## Task 3: Install Docker

**Objective:** Make sure Docker and Docker Compose are available wherever the components will run

> **Track A:** perform the following steps on **each of the three VMs**.
> **Track B:** verify the steps are already satisfied on the Docker host and skip the installation.

### Subtask 3.1: Install Docker

**Goal:** Install the Docker engine

**Task Description:**
- Connect to each VM via SSH (Track A)
- Update system packages using the distribution's package manager
- Install the Docker engine package
- Start the Docker daemon and configure it to start automatically on boot
- Add the current OS user to the `docker` group so Docker commands can be run without `sudo`
- Verify Docker is installed and working by checking the version and running a test container

**Acceptance Criteria:**
- [ ] Docker installed and running wherever Jenkins will run
- [ ] Docker installed and running wherever SonarQube will run
- [ ] Docker installed and running wherever Nexus will run
- [ ] Docker daemon starts automatically on boot
- [ ] Current user can run Docker commands without sudo

### Subtask 3.2: Install Docker Compose

**Goal:** Install Docker Compose

**Task Description:**
- Install Docker Compose either as a plugin (via the package manager) or as a standalone binary
- Verify Docker Compose is available and check its version

**Acceptance Criteria:**
- [ ] Docker Compose installed and verified everywhere it is needed

**Resources:**
- [Docker Install on Linux](https://docs.docker.com/engine/install/)
- [Docker Compose Install](https://docs.docker.com/compose/install/)

---

## Task 4: Deploy Jenkins

**Objective:** Deploy Jenkins in Docker — on `jenkins-vm` (Track A) or on the Docker host (Track B)

### Subtask 4.1: Create Jenkins Docker Compose Configuration

**Goal:** Create and start the Jenkins container

**Task Description:**
- Connect to `jenkins-vm` via SSH (Track A) or open the `jenkins/` directory on the Docker host (Track B)
- Create a dedicated working directory for the Jenkins Docker Compose project
- Create a `docker-compose.yml` file that defines the Jenkins service with:
  - Official Jenkins LTS image (`jenkins/jenkins:lts`)
  - `root` user to allow Docker socket access
  - Port 8080 published on the host
  - Port 50000 published (for Jenkins agent connections)
  - Named volume for persistent Jenkins home directory
  - Docker socket mounted from the host (enables Docker-in-Docker builds)
  - Restart policy set to `unless-stopped`
  - Health check targeting the Jenkins login endpoint
  - **Track B only:** attached to both `jenkins-net` and the external `ci-net`
- Start all services using Docker Compose in detached mode
- Monitor container logs to confirm Jenkins has fully initialized
- Verify Jenkins is responding on port 8080 locally

**Acceptance Criteria:**
- [ ] `docker-compose.yml` created for Jenkins
- [ ] Jenkins container running and reported as healthy
- [ ] Port 8080 responding locally where Jenkins runs
- [ ] Jenkins home persisted in a named volume

### Subtask 4.2: Complete Jenkins Initial Setup

**Goal:** Complete the Jenkins setup wizard and install required plugins

**Task Description:**

> Access Jenkins from the host machine at `http://192.168.56.10:8080` (Track A) or `http://localhost:8080` (Track B). If you complete the optional reverse proxy task, access will later switch to `https://jenkins.ci.local`.

- Retrieve the initial admin password from the Jenkins container's secrets file
- Complete the setup wizard:
  - Enter the initial admin password
  - Choose "Install suggested plugins" and wait for installation to complete
  - Create the first admin user account
  - Set the Jenkins URL to the address at which Jenkins is actually reachable (for example `http://192.168.56.10:8080`, or `https://jenkins.ci.local` if the optional reverse proxy is configured)
- Install additional required plugins via Manage Jenkins → Plugins → Available plugins:
  - Maven Integration
  - NodeJS
  - SonarQube Scanner
  - Nexus Artifact Uploader
  - Docker Pipeline
  - Credentials Binding
- Configure build tools via Manage Jenkins → Tools:
  - Add a JDK installation
  - Add a Maven installation
  - Add a Node.js installation

**Acceptance Criteria:**
- [ ] Jenkins setup wizard completed
- [ ] Admin user created
- [ ] Jenkins URL configured to the address at which Jenkins is reachable
- [ ] All required plugins installed
- [ ] Build tools (JDK, Maven, Node.js) configured

**Resources:**
- [Jenkins Initial Setup](https://www.jenkins.io/doc/book/installing/linux/#setup-wizard)
- [Jenkins Plugin Management](https://www.jenkins.io/doc/book/managing/plugins/)

---

## Task 5: Deploy SonarQube

**Objective:** Deploy SonarQube with PostgreSQL — on `sonarqube-vm` (Track A) or on the Docker host (Track B)

### Subtask 5.1: Configure OS Prerequisites for SonarQube

**Goal:** Set required kernel parameters on the machine that runs the SonarQube container

> These parameters are set on the **Docker host kernel**, not inside the container. On Track A this is `sonarqube-vm`; on Track B this is your Docker host. On Docker Desktop for Windows/macOS the parameters must be applied inside the Docker VM.

**Task Description:**
- Connect to the machine that will run SonarQube
- SonarQube requires elevated OS-level limits to function correctly. Configure the following kernel parameters permanently (they must survive a reboot):
  - Set `vm.max_map_count` to `524288` in `/etc/sysctl.conf`
  - Set `fs.file-max` to `131072` in `/etc/sysctl.conf`
  - Apply the changes immediately without rebooting
- Configure system-wide file descriptor and process limits permanently in `/etc/security/limits.conf`:
  - Soft and hard `nofile` limit: `131072`
  - Soft and hard `nproc` limit: `8192`
- Verify the kernel parameters are applied correctly

**Acceptance Criteria:**
- [ ] `vm.max_map_count` set to 524288 (persistent across reboots)
- [ ] `fs.file-max` set to 131072 (persistent across reboots)
- [ ] File descriptor and process limits configured in `/etc/security/limits.conf`
- [ ] Kernel parameters verified as active

**Resources:**
- [SonarQube Requirements](https://docs.sonarqube.org/latest/requirements/requirements/)

### Subtask 5.2: Create SonarQube Docker Compose Configuration

**Goal:** Create and start SonarQube and PostgreSQL containers

**Task Description:**
- Create a dedicated working directory for the SonarQube Docker Compose project
- Create a `docker-compose.yml` file that defines two services sharing a private Docker network:

  **PostgreSQL service:**
  - Official PostgreSQL 15 Alpine image
  - Named volume for persistent database data
  - Environment variables for database name, user, and password
  - Health check using `pg_isready`
  - Restart policy: `unless-stopped`
  - **No published ports** — reachable only from SonarQube over the internal network

  **SonarQube service:**
  - Official SonarQube Community image
  - Depends on PostgreSQL service being healthy before starting
  - Port 9000 published on the host
  - Named volumes for SonarQube data, extensions, and logs
  - Environment variables pointing to the PostgreSQL container (JDBC URL, username, password)
  - Health check targeting the SonarQube system status API endpoint
  - Restart policy: `unless-stopped`
  - **Track B only:** attached to both `sonarqube-net` and the external `ci-net`

- Start all services using Docker Compose in detached mode
- Monitor the SonarQube container logs — it takes 1-2 minutes to fully initialize
- Verify both containers are healthy and SonarQube is responding on port 9000 locally

**Acceptance Criteria:**
- [ ] `docker-compose.yml` created with both PostgreSQL and SonarQube services
- [ ] PostgreSQL container running and healthy, with no published port
- [ ] SonarQube container running and healthy
- [ ] SonarQube connected to PostgreSQL (confirmed in container logs)
- [ ] Port 9000 responding locally where SonarQube runs

### Subtask 5.3: Complete SonarQube Initial Setup

**Goal:** Configure SonarQube and prepare it for Jenkins integration

**Task Description:**

> Access SonarQube from the host machine at `http://192.168.56.11:9000` (Track A) or `http://localhost:9000` (Track B).

- Log in with the default credentials (`admin` / `admin`)
- Change the default admin password immediately when prompted
- Verify the PostgreSQL database connection is active: Administration → System
- Create a SonarQube project for the backend:
  - Navigate to Projects → Create Project (manually)
  - Set the project key to `mock-ecommerce-backend`
  - Set the display name to `Mock E-Commerce Backend`
- Create a SonarQube project for the frontend:
  - Navigate to Projects → Create Project (manually)
  - Set the project key to `mock-ecommerce-frontend`
  - Set the display name to `Mock E-Commerce Frontend`
- Generate a dedicated authentication token for each project:
  - Navigate to My Account → Security → Generate Tokens
  - Create token named `jenkins-backend` for the backend project
  - Create token named `jenkins-frontend` for the frontend project
  - Copy and store both tokens securely — they will not be shown again
  - Add each token as a separate Jenkins credential:
    - ID: `sonarqube-token-backend` — Kind: Secret text
    - ID: `sonarqube-token-frontend` — Kind: Secret text

**Acceptance Criteria:**
- [ ] Default admin password changed
- [ ] PostgreSQL connection status verified in system administration
- [ ] Project `mock-ecommerce-backend` created
- [ ] Project `mock-ecommerce-frontend` created
- [ ] Token `jenkins-backend` generated and stored as Jenkins credential `sonarqube-token-backend`
- [ ] Token `jenkins-frontend` generated and stored as Jenkins credential `sonarqube-token-frontend`

---

## Task 6: Deploy Nexus

**Objective:** Deploy Nexus Repository Manager — on `nexus-vm` (Track A) or on the Docker host (Track B)

### Subtask 6.1: Create Nexus Docker Compose Configuration

**Goal:** Create and start the Nexus container

**Task Description:**
- Connect to `nexus-vm` via SSH (Track A) or open the `nexus/` directory on the Docker host (Track B)
- Create a dedicated working directory for the Nexus Docker Compose project
- Create a `docker-compose.yml` file that defines the Nexus service with:
  - Official Sonatype Nexus 3 image (`sonatype/nexus3:latest`)
  - Port 8081 published on the host
  - Named volume for persistent Nexus data (`/nexus-data`)
  - JVM memory settings via the `INSTALL4J_ADD_VM_PARAMS` environment variable (minimum 1 GB heap, maximum 2 GB)
  - Restart policy: `unless-stopped`
  - Health check targeting the Nexus status REST API endpoint
  - **Track B only:** attached to both `nexus-net` and the external `ci-net`
- Start the service using Docker Compose in detached mode
- Monitor container logs — Nexus takes 2-3 minutes to fully initialize
- Verify Nexus is responding on port 8081 locally

**Acceptance Criteria:**
- [ ] `docker-compose.yml` created for Nexus
- [ ] Nexus container running and reported as healthy
- [ ] Port 8081 responding locally where Nexus runs
- [ ] Nexus data persisted in a named volume

### Subtask 6.2: Complete Nexus Initial Setup

**Goal:** Configure Nexus repositories and users for CI/CD integration

**Task Description:**

> Access Nexus from the host machine at `http://192.168.56.12:8081` (Track A) or `http://localhost:8081` (Track B).

- Retrieve the auto-generated initial admin password from inside the Nexus container at `/nexus-data/admin.password`
- Log in with `admin` and the retrieved password; set a new secure admin password when prompted
- Configure anonymous access according to your security requirements

**Backend repositories (Java JAR artifacts — Maven format):**
- Create Maven hosted repository `maven-releases`:
  - Format: `maven2 (hosted)`
  - Version policy: Release
  - Deployment policy: Disable redeploy (prevents overwriting a released artifact)
- Create Maven hosted repository `maven-snapshots`:
  - Format: `maven2 (hosted)`
  - Version policy: Snapshot
  - Deployment policy: Allow redeploy (snapshots are rebuilt on every commit)
- Create Maven group repository `maven-public`:
  - Format: `maven2 (group)`
  - Add `maven-releases`, `maven-snapshots`, and `maven-central` as members
  - Used as a single download URL for resolving all dependencies

**Frontend repositories (ZIP archive artifacts — Raw format):**
- Create Raw hosted repository `raw-releases`:
  - Format: `raw (hosted)`
  - Deployment policy: Disable redeploy
  - Used to store versioned frontend build archives (e.g., `frontend-1.0.0.zip`)
- Create Raw hosted repository `raw-snapshots`:
  - Format: `raw (hosted)`
  - Deployment policy: Allow redeploy
  - Used to store snapshot frontend build archives (e.g., `frontend-1.0.0-SNAPSHOT.zip`)

> **Why Raw and not npm?** The frontend build output is a ZIP archive of static files (`dist/` folder), not a reusable npm library. Raw repositories accept any file type and use a simple HTTP PUT for upload — no special tooling required.

**Create a dedicated CI user for Jenkins:**
- Navigate to Security → Users → Create user
- User ID: `jenkins`
- Assign the `nx-admin` role (or a custom role with deploy permissions on all four repositories)
- Record the credentials securely — these will be added to Jenkins as the `nexus-credentials` credential

**Acceptance Criteria:**
- [ ] Admin password changed
- [ ] `maven-releases` Maven hosted repository created (Release, Disable redeploy)
- [ ] `maven-snapshots` Maven hosted repository created (Snapshot, Allow redeploy)
- [ ] `maven-public` Maven group repository created (aggregates releases, snapshots, central)
- [ ] `raw-releases` Raw hosted repository created (Disable redeploy)
- [ ] `raw-snapshots` Raw hosted repository created (Allow redeploy)
- [ ] Jenkins CI user created with deploy permissions on all repositories

---

## Task 7: Configure Jenkins Integration with SonarQube and Nexus

**Objective:** Set up Jenkins credentials and configure cross-component service integrations

### Subtask 7.1: Configure Jenkins Credentials

**Goal:** Add all required SonarQube tokens and Nexus credentials to the Jenkins credential store

**Task Description:**
- Access Jenkins at its configured URL
- Navigate to Manage Jenkins → Credentials → System → Global credentials (unrestricted)
- Add the SonarQube token for the **backend** project:
  - Kind: Secret text
  - Secret value: the `jenkins-backend` token generated in Task 5.3
  - ID: `sonarqube-token-backend`
  - Description: `SonarQube Token - Backend`
- Add the SonarQube token for the **frontend** project:
  - Kind: Secret text
  - Secret value: the `jenkins-frontend` token generated in Task 5.3
  - ID: `sonarqube-token-frontend`
  - Description: `SonarQube Token - Frontend`
- Add the Nexus CI user credentials:
  - Kind: Username with password
  - Username: `jenkins` (the Nexus CI user created in Task 6.2)
  - Password: the Nexus CI user password
  - ID: `nexus-credentials`
  - Description: `Nexus Repository Manager Credentials`
- Add Git credentials if required by your source code repository:
  - Kind: SSH Username with private key, or Username with password
  - ID: `git-credentials`

**Acceptance Criteria:**
- [ ] `sonarqube-token-backend` credential added to Jenkins
- [ ] `sonarqube-token-frontend` credential added to Jenkins
- [ ] `nexus-credentials` credential added to Jenkins
- [ ] Git credentials added if required
- [ ] No secret values visible in plain text in the Jenkins UI

### Subtask 7.2: Configure SonarQube Server in Jenkins

**Goal:** Point Jenkins to the SonarQube server for code quality analysis

**Task Description:**
- Navigate to Manage Jenkins → System → SonarQube servers section
- Add a new SonarQube server entry:
  - Name: `SonarQube`
  - Server URL:
    - **Track A:** the host-only IP address of `sonarqube-vm` on port 9000 (e.g., `http://192.168.56.11:9000`)
    - **Track B:** the SonarQube container name on the shared network (e.g., `http://sonarqube:9000`)
  - Server authentication token: leave empty — each pipeline stage will pass its own project-specific token via the `-Dsonar.token` parameter, using the `sonarqube-token-backend` or `sonarqube-token-frontend` credential respectively

> Use direct component-to-component communication over the host-only network (Track A) or the shared `ci-net` Docker network (Track B). This is permitted by the `Jenkins → SonarQube:9000` rule defined in the access matrix in Task 1.2. If the optional reverse proxy is configured, `https://sonarqube.ci.local` may be used instead.

- Save the configuration
- Configure SonarScanner as a global tool: Manage Jenkins → Tools → SonarQube Scanner installations → Add SonarQube Scanner:
  - Name: `SonarScanner`
  - Install automatically: enabled

**Acceptance Criteria:**
- [ ] SonarQube server entry `SonarQube` configured in Jenkins System settings
- [ ] Server URL uses the host-only IP (Track A) or the container name on `ci-net` (Track B)
- [ ] `SonarScanner` tool configured in Jenkins Tools (auto-install enabled)

### Subtask 7.3: Configure Nexus Connection in Jenkins

**Goal:** Confirm Jenkins can reach all Nexus repositories and credentials are available for pipeline use

**Task Description:**
- Nexus connectivity is configured at the pipeline level (in `build.gradle` distribution management for Maven repositories and via HTTP PUT for Raw repositories) rather than in Jenkins system settings
- Verify network reachability: from the Jenkins container, confirm that Nexus is accessible on port 8081

> **Track A:** use the host-only IP of `nexus-vm`. **Track B:** use the Nexus container name on `ci-net`. This is permitted by the `Jenkins → Nexus:8081` rule in the access matrix.

- Confirm the `nexus-credentials` credential is available in the Jenkins credential store
- Document the Nexus address, port, and all four repository names for use in pipeline configuration:

| Repository | Format | Purpose |
|---|---|---|
| `maven-releases` | Maven | Backend JAR release artifacts |
| `maven-snapshots` | Maven | Backend JAR snapshot artifacts |
| `raw-releases` | Raw | Frontend ZIP release archives |
| `raw-snapshots` | Raw | Frontend ZIP snapshot archives |

**Acceptance Criteria:**
- [ ] Nexus reachable from Jenkins on port 8081
- [ ] `nexus-credentials` available in the Jenkins credential store
- [ ] All four repository names and the Nexus URL documented for pipeline configuration

**Resources:**
- [Jenkins Credentials Management](https://www.jenkins.io/doc/book/using/using-credentials/)
- [SonarQube Scanner for Jenkins](https://docs.sonarqube.org/latest/analysis/scan/sonarscanner-for-jenkins/)

---

## Task 8: Verify Complete Integration

**Objective:** Confirm all three components and their integrations are working end-to-end

### Subtask 8.1: Verify Service Health

**Goal:** Confirm every container reports a healthy status and every service answers on its port

**Task Description:**
- On each machine, list the running containers and verify the reported health status:
  - Jenkins → port 8080 → healthy
  - SonarQube → port 9000 → healthy
  - PostgreSQL → internal only → healthy
  - Nexus → port 8081 → healthy
- From the host machine, confirm each service's health endpoint returns HTTP 200:
  - Jenkins: `/login`
  - SonarQube: `/api/system/status`
  - Nexus: `/service/rest/v1/status`
- If any service is unhealthy, investigate the following:
  - Confirm the container is running and inspect its logs
  - Confirm the firewall or Docker network allows traffic on the correct port
  - Confirm the health check endpoint returns HTTP 200 from within the machine itself
  - For SonarQube, confirm the kernel parameters from Task 5.1 are active

**Acceptance Criteria:**
- [ ] Jenkins container healthy; `/login` returns HTTP 200 from the host machine
- [ ] SonarQube container healthy; `/api/system/status` returns HTTP 200 from the host machine
- [ ] PostgreSQL container healthy and not reachable from the host machine
- [ ] Nexus container healthy; `/service/rest/v1/status` returns HTTP 200 from the host machine

### Subtask 8.2: Run End-to-End Integration Test Pipeline

**Goal:** Verify Jenkins-SonarQube and Jenkins-Nexus integrations work end-to-end through a pipeline

**Task Description:**
- Create a new test pipeline in Jenkins (New Item → Pipeline)
- The pipeline should include the following stages:
  1. **Docker Test** — run a simple container (e.g., `hello-world`) to confirm Docker-in-Docker is working
  2. **SonarQube Connectivity** — use the `withSonarQubeEnv` step to confirm Jenkins can reach the configured SonarQube server and authenticate with the stored token
  3. **Nexus Connectivity** — use the `nexus-credentials` credential to make an authenticated HTTP request to the Nexus status API
- Run the pipeline and verify all three stages complete successfully
- Test access to all three services from a browser on the host machine
- Test data persistence: restart Docker Compose on each machine (Track A) or restart all stacks (Track B), then verify all services recover with data intact
- **Track A only:** reboot one VM and confirm the containers start automatically and the static IP is preserved

**Acceptance Criteria:**
- [ ] All three pipeline stages pass without errors
- [ ] Jenkins accessible from the host machine
- [ ] SonarQube accessible from the host machine
- [ ] Nexus accessible from the host machine
- [ ] Docker-in-Docker functional in Jenkins
- [ ] Data persists after container restarts on all machines
- [ ] Services start automatically after a VM or host reboot

### Subtask 8.3: Document the Setup

**Goal:** Document the complete infrastructure for reference and submission

**Task Description:**
- Create `docs/infrastructure-summary.md` with:
  - The chosen deployment track per component, and the justification
  - **Track A:** VM names, allocated CPU/RAM/disk, OS version, adapter configuration, host-only IP addresses
  - **Track B:** Docker and Compose versions, Docker network names and drivers, published port mappings
  - Firewall rules or published-port restrictions applied, mapped back to the access matrix
  - Named volumes used per service, and what each one persists
- Create `docs/service-configuration.md` with:
  - Jenkins plugins installed and configured tools
  - SonarQube project key and the credential ID used for Jenkins integration
  - Nexus repository names and Jenkins CI user details
  - Credential IDs used in Jenkins (never include actual secret values)
- Create an architecture diagram (hand-drawn or digital) showing:
  - The three components and where each one runs (VM or container)
  - The network layout (host-only subnet or Docker networks) and published ports
  - Inter-component communication paths
  - The reverse proxy layer, if the optional task was completed

**Acceptance Criteria:**
- [ ] Infrastructure summary document created with all required details
- [ ] Service configuration document created
- [ ] Architecture diagram created
- [ ] No secrets or passwords included in any documentation

---

## Optional Task: nginx Reverse Proxy with Host-Based Routing

> **This task is optional.** The core assignment is complete without it — services are then accessed directly by `IP:port`. Completing this task adds a single entry point with friendly hostnames and TLS termination, and counts toward the bonus portion of the grade.

**Objective:** Deploy an nginx reverse proxy that routes incoming requests to the correct CI component based on the requested hostname, and terminates TLS

### Optional Subtask O.1: Deploy nginx

**Goal:** Run nginx as the single entry point in front of the three components

**Task Description:**
- Choose where nginx will run:
  - **Track A:** a small dedicated VM (1 vCPU / 1 GB RAM, host-only IP `192.168.56.5`), or nginx installed on one of the existing VMs
  - **Track B:** an `nginx:alpine` container attached to the `ci-net` network, publishing ports 80 and 443
- Deploy nginx via Docker Compose with:
  - Ports 80 and 443 published on the host
  - The nginx configuration mounted from a versioned file in your repository
  - The TLS certificate and key mounted read-only
  - Restart policy: `unless-stopped`

**Acceptance Criteria:**
- [ ] nginx running and reachable from the host machine on ports 80 and 443
- [ ] nginx configuration stored as a file in the repository, not edited inside the container

### Optional Subtask O.2: Configure Host-Based Routing

**Goal:** Route requests to the correct upstream based on the `Host` header

**Task Description:**
- Define three upstreams pointing at the components:

| Hostname | Upstream (Track A) | Upstream (Track B) |
|---|---|---|
| `jenkins.ci.local` | `192.168.56.10:8080` | `jenkins:8080` |
| `sonarqube.ci.local` | `192.168.56.11:9000` | `sonarqube:9000` |
| `nexus.ci.local` | `192.168.56.12:8081` | `nexus:8081` |

- Create one `server` block per hostname, each proxying to its upstream
- Add a **default catch-all `server` block** that returns HTTP 404 for any unmatched hostname
- Set the proxy headers required for the applications to generate correct links and detect the original client:
  - `Host`, `X-Real-IP`, `X-Forwarded-For`, `X-Forwarded-Proto`
- Increase `client_max_body_size` (for example to `1G`) so large artifact uploads to Nexus are not rejected
- Increase proxy read and send timeouts for long-running Jenkins and Nexus requests
- Add `/etc/hosts` entries on the host machine mapping all three hostnames to the nginx address
- Validate the configuration syntax and reload nginx

**Acceptance Criteria:**
- [ ] `jenkins.ci.local` routes to Jenkins
- [ ] `sonarqube.ci.local` routes to SonarQube
- [ ] `nexus.ci.local` routes to Nexus
- [ ] Unmatched hostnames return HTTP 404 from the default server block
- [ ] Proxy headers set correctly; large uploads to Nexus succeed
- [ ] `/etc/hosts` entries documented

### Optional Subtask O.3: Configure TLS Termination and HTTP Redirect

**Goal:** Terminate TLS at nginx and force all traffic over HTTPS

**Task Description:**
- Generate a self-signed certificate covering all three hostnames (use a SAN certificate or a wildcard for `*.ci.local`)
  - Optionally, create a local CA with `mkcert` or `openssl` and trust it on the host machine so the browser shows a valid certificate
- Configure the HTTPS listener on port 443 with the certificate and key
- Configure the HTTP listener on port 80 to return a **301 redirect** to the HTTPS equivalent of the same URL
- Update the **Jenkins URL** setting to `https://jenkins.ci.local` so build notifications and webhook callbacks reference the correct address
- Optionally update the SonarQube and Nexus base URLs to their HTTPS hostnames
- Verify in a browser that all three services load over HTTPS and that HTTP requests are redirected

**Acceptance Criteria:**
- [ ] Self-signed (or locally trusted) certificate covers all three hostnames
- [ ] HTTPS listener configured with the certificate
- [ ] HTTP requests redirect to HTTPS with status 301
- [ ] `https://jenkins.ci.local` → Jenkins
- [ ] `https://sonarqube.ci.local` → SonarQube
- [ ] `https://nexus.ci.local` → Nexus
- [ ] Jenkins URL updated to the HTTPS hostname
- [ ] The integration test pipeline from Task 8.2 still passes after the switch

**Resources:**
- [nginx Reverse Proxy Guide](https://docs.nginx.com/nginx/admin-guide/web-server/reverse-proxy/)
- [nginx server_name Directive](https://nginx.org/en/docs/http/server_names.html)
- [Configuring HTTPS Servers in nginx](https://nginx.org/en/docs/http/configuring_https_servers.html)
- [Jenkins Behind a Reverse Proxy](https://www.jenkins.io/doc/book/system-administration/reverse-proxy-configuration-with-jenkins/)

---

## Acceptance Criteria

### Planning and Network
- [ ] Deployment track chosen and justified per component
- [ ] Network layout implemented (host-only network with static IPs, or user-defined Docker networks)
- [ ] Access matrix documented and enforced (firewall rules or restricted published ports)
- [ ] PostgreSQL is internal-only and not reachable from the host machine

### Infrastructure
- [ ] Three VMs created with appropriate resources (Track A) or three isolated Compose projects on a prepared Docker host (Track B)
- [ ] SSH access working on all VMs (Track A)
- [ ] Docker and Docker Compose installed and running wherever components run

### Services
- [ ] Jenkins container running and healthy
- [ ] SonarQube and PostgreSQL containers running and healthy
- [ ] Nexus container running and healthy
- [ ] All services configured (admin passwords changed, projects and repositories created)
- [ ] All persistent data stored in named volumes

### Integration
- [ ] Jenkins accessible from the host machine
- [ ] SonarQube accessible from the host machine
- [ ] Nexus accessible from the host machine
- [ ] Jenkins-SonarQube integration verified
- [ ] Jenkins-Nexus integration verified
- [ ] Docker-in-Docker working in Jenkins
- [ ] End-to-end integration test pipeline passing
- [ ] Services and data survive a restart of the containers and of the VM/host

### Optional — Reverse Proxy
- [ ] nginx deployed as a single entry point
- [ ] Host-based routing configured for all three hostnames, with a 404 catch-all
- [ ] TLS termination configured and HTTP redirected to HTTPS

---

## Submission Instructions

1. Create your repository from the template repo: use the **"Use this template"** option on the template repository and name your new repository `m5.1-ci-environment-configuration-<your-github-username>` (replace `<your-github-username>` with your actual GitHub username, e.g. `m5.1-ci-environment-configuration-ivanov`)
2. Create a new branch: `homework-5.1-ci-environment-configuration`
3. Complete all tasks in the `homework/5.1-ci-environment-configuration/` directory
4. Include all required files:
   - `docs/infrastructure-summary.md` — deployment track, VM/container layout, networks, volumes
   - `docs/service-configuration.md` — Jenkins, SonarQube, Nexus configuration
   - `docs/architecture-diagram.png` (or `.md` with ASCII diagram)
   - `jenkins/docker-compose.yml`
   - `sonarqube/docker-compose.yml`
   - `nexus/docker-compose.yml`
   - `Vagrantfile` or VM provisioning notes — **Track A only**
   - `nginx/nginx.conf` and `nginx/docker-compose.yml` — **optional task only**
   - `pipelines/integration-test.Jenkinsfile`
   - `screenshots/` — screenshots of:
     - VirtualBox Manager showing all three VMs running (Track A) or `docker ps` showing all stacks healthy (Track B)
     - All three services accessible in a browser
     - Integration test pipeline passing in Jenkins
     - Network configuration (host-only network settings or `docker network inspect ci-net`)
     - *(Optional)* All three hostnames served over HTTPS through nginx
   - `README.md` — complete setup guide
5. Create a Pull Request with a comprehensive description
6. Tag your trainer as reviewer

---

## Grading Criteria

### Criteria

1. **Planning and Network Configuration (20 Points)**
   - **8 Points**: A deployment track (Track A — VirtualBox VMs, Track B — Docker host, or a documented mixed layout) is chosen and justified against the actual workstation resources (CPU, RAM, disk); the choice and its trade-offs are documented in `docs/infrastructure-summary.md`.
   - **7 Points**: The network layout is implemented correctly — a host-only network with DHCP disabled and static IP addresses on every VM (Track A), or user-defined Docker networks with components reaching each other by container name (Track B); the layout is shown in a screenshot (`VBoxManage`/VM network settings or `docker network inspect ci-net`).
   - **5 Points**: The access matrix is enforced — PostgreSQL is reachable only from SonarQube, and no unnecessary ports are exposed to the host or the network.

2. **Infrastructure Provisioning (20 Points)**
   - **12 Points**: The VMs are created with the required CPU, RAM, disk, and networking (Track A), or the Docker host is prepared with isolated Compose projects, networks, and named volumes for every component (Track B); the layout is documented and shown in screenshots (VirtualBox Manager or `docker ps`).
   - **8 Points**: Docker and Docker Compose are installed and functional wherever components run; versions and verification output are documented.

3. **Services (35 Points)**
   - **13 Points**: Jenkins is running with persistent storage; Docker-in-Docker (or an equivalent Docker access method) is functional; the required plugins and tools (JDK, Node.js, Gradle/Maven, SonarQube Scanner) are configured; security is not disabled.
   - **13 Points**: SonarQube and PostgreSQL are running with persistent volumes; the host OS prerequisites (`vm.max_map_count`, `fs.file-max`, ulimits) are configured; the frontend and backend projects and an analysis token are created; database credentials are not hardcoded in the repository.
   - **9 Points**: Nexus is running with persistent storage; the `maven-releases`, `maven-snapshots`, `maven-public`, `raw-releases`, and `raw-snapshots` repositories are created with the required settings; a dedicated Jenkins CI user with minimal privileges is created.

4. **Integration and Verification (25 Points)**
   - **8 Points**: The Jenkins–SonarQube integration is configured (server URL, token stored in Jenkins credentials, webhook back to Jenkins) and verified by an analysis run.
   - **8 Points**: The Jenkins–Nexus integration is configured (credentials stored in Jenkins) and verified by an artifact upload.
   - **5 Points**: The end-to-end integration test pipeline (`pipelines/integration-test.Jenkinsfile`) passes, and data persistence is verified after restarting the stacks or VMs.
   - **4 Points**: The documentation is complete — `docs/infrastructure-summary.md`, `docs/service-configuration.md`, the architecture diagram, and a `README.md` setup guide; the repository and Pull Request follow the Submission Instructions.

---

### Total Points: 100 base + 10 bonus

### Bonus Challenges (Up to +10 Points)

- **+6 Points**: The optional nginx reverse proxy is deployed with host-based routing to Jenkins, SonarQube, and Nexus, a 404 catch-all for unknown hosts, and its configuration stored as a versioned file in the repository.
- **+4 Points**: TLS termination is configured on the reverse proxy with an HTTP→HTTPS redirect, and all three services are reachable by hostname over HTTPS.

---

### Evaluation Guidelines

- **Exceeds Expectations (90–110%)**: All three components run with persistent storage, isolated networking, and a verified access matrix; both integrations and the integration test pipeline pass, and persistence survives a restart; documentation lets a reviewer reproduce the environment; the optional reverse proxy is attempted.
- **Meets Expectations (70–89%)**: Jenkins, SonarQube, and Nexus are running and integrated; the integration test pipeline passes; minor gaps in network isolation, security settings, persistence verification, or documentation.
- **Needs Improvement (50–69%)**: All components are deployed but one integration is missing or not verified; exposed ports or disabled security; persistence not verified; documentation or screenshots incomplete.
- **Unsatisfactory (<50%)**: One or more components are not deployed or not functional; no integration between components; documentation and evidence largely missing.

---

## Bonus Challenges

- Complete the **optional nginx reverse proxy task** (host-based routing plus TLS termination)
- Provision the entire environment with **Vagrant** so that `vagrant up` recreates all three VMs, their networking, and their services from scratch
- Automate OS and service configuration with **Ansible** instead of manual SSH steps
- Implement **Jenkins Configuration as Code (JCasC)** to automate Jenkins plugin and tool setup on first boot
- Set up automated backups of Docker named volumes to a directory on the host machine using a cron job
- Configure a **Jenkins controller/agent architecture** — add a separate VM or container as a Jenkins build agent and connect it to the controller
- Add basic monitoring of all components (for example a Prometheus + Grafana stack with node and container metrics)
- Replace the self-signed certificate with a locally trusted CA using `mkcert`, so browsers show a valid certificate for all hostnames

---

## Resources

- [VirtualBox User Manual](https://www.virtualbox.org/manual/)
- [VirtualBox Virtual Networking](https://www.virtualbox.org/manual/ch06.html)
- [Vagrant Documentation](https://developer.hashicorp.com/vagrant/docs)
- [Docker Documentation](https://docs.docker.com/)
- [Docker Networking Overview](https://docs.docker.com/network/)
- [Docker Compose Specification](https://docs.docker.com/compose/compose-file/)
- [Docker Volumes](https://docs.docker.com/storage/volumes/)
- [Jenkins Documentation](https://www.jenkins.io/doc/)
- [SonarQube Requirements](https://docs.sonarqube.org/latest/requirements/requirements/)
- [Nexus Repository Manager](https://help.sonatype.com/repomanager3)
- [nginx Documentation](https://nginx.org/en/docs/)

---

## Tips

- **Check your resources before you start** — three VMs consume 16 GB of RAM together. If your workstation cannot handle that, choose Track B or a mixed layout rather than under-provisioning SonarQube
- **Use host-only networking for stable addressing (Track A)** — NAT alone gives the VMs addresses that are not reachable from the host or from each other; disable DHCP on the host-only network and assign static IPs so the addresses survive reboots
- **Use container names, not `localhost`, for integration (Track B)** — inside a container, `localhost` refers to that container; components must reach each other by container name over the shared `ci-net` network
- **`vm.max_map_count` is set on the host kernel, not in the container** — SonarQube will fail to start with a cryptic Elasticsearch error if this is skipped
- **SonarQube startup time** — SonarQube takes 1-2 minutes after container start before it is ready; the health check will report unhealthy during this period
- **Nexus startup time** — Nexus takes 2-3 minutes to fully initialize; monitor container logs during startup
- **Always use named volumes** — removing a container is routine; losing the Jenkins home or the Nexus artifact store is not
- **Take VM snapshots before risky changes (Track A)** — a snapshot after a clean install saves a full reinstall when an experiment goes wrong
- **Suspend VMs or stop stacks when not in use** to free RAM on the workstation
- **The Jenkins URL must match how Jenkins is actually reached** — build notifications and webhook callbacks use this value, so update it if you later add the reverse proxy
- **Increase `client_max_body_size` in nginx (optional task)** — the default 1 MB limit will silently break artifact uploads to Nexus

---
