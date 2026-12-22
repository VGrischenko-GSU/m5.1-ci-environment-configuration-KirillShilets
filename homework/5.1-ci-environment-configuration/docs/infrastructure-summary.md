# Infrastructure summary

## Deployment decision

Track B: Docker Desktop on the Windows workstation. The workstation has 12 logical CPUs and approximately 15.9 GiB RAM. Approximately 89.6 GiB was free on C: when provisioning started. Docker's Linux environment reports 12 CPUs and approximately 7.7 GiB RAM. The existing bank-local cluster was stopped for the CI lab to avoid exhausting shared memory. Containers avoid the memory overhead of three separate Linux VMs, while separate Compose projects and networks isolate the stacks.

Docker Engine 29.9.2 and Docker Compose v5.6.1 were present at provisioning. All services use `unless-stopped` restart policies.

## Network and access

| Source | Destination | Port | Purpose |
| --- | --- | --- | --- |
| Host loopback | Jenkins | 8080 | Web UI |
| Host loopback | SonarQube | 9000 | Web UI |
| Host loopback | Nexus | 8081 | Web UI |
| Jenkins | SonarQube | 9000 | Analysis and API |
| SonarQube | Jenkins | 8080 | Analysis webhook |
| Jenkins | Nexus | 8081 | Artifact upload |
| SonarQube | PostgreSQL | 5432 | Internal database access |

Three separate project networks (`jenkins_jenkins-net`, `sonarqube_sonarqube-net`, `nexus_nexus-net`) and the external shared bridge `ci-net` are used. The database is attached only to the internal SonarQube network and has no published port. Web ports bind to `127.0.0.1`. Jenkins agent port 50000 is not published because no external agents are used.

Docker networks give service-level connectivity isolation; membership in `ci-net` does not enforce a directional firewall policy. Access to the Docker socket is privileged: a Jenkins job with socket access can control the Docker daemon and must be treated as trusted.

## Storage

| Named volume | Data |
| --- | --- |
| `jenkins_jenkins_home` | Jenkins configuration, jobs and credentials |
| `sonarqube_postgres_data` | PostgreSQL database |
| `sonarqube_sonarqube_data` | SonarQube data |
| `sonarqube_sonarqube_extensions` | SonarQube extensions |
| `sonarqube_sonarqube_logs` | SonarQube logs |
| `nexus_nexus_data` | Nexus configuration and artifacts |

## SonarQube prerequisites

At setup, `vm.max_map_count=524288` was applied to the Linux kernel used by Docker Desktop. The existing `fs.file-max` exceeded 131072. The SonarQube Compose file sets `nofile` to 131072 and `nproc` to 8192 for the container. After a full WSL shutdown Docker Desktop reset the parameter to 262144; a tested `.wslconfig` kernel argument did not prevent that reset and was removed. Use `start.ps1` to reapply it when starting the lab. Automatic persistence at every WSL start is not established.

## Verification performed

All four containers reported healthy after restarting each Compose project. Jenkins retained its job and administrator login; SonarQube retained both projects; Nexus retained its configured repositories. PostgreSQL has no published port; a connection attempt from Jenkins to the database container's private IP and a host connection to localhost:5432 both failed. The smoke analysis processed one sample JavaScript file and returned Quality Gate `OK`.

This verifies container and WSL restart recovery, not a full workstation reboot. The smoke analysis checks the integration; it is not an analysis of the e-commerce application.
