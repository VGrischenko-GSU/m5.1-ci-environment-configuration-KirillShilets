## Rubric for Homework 5.1: CI Environment Configuration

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
