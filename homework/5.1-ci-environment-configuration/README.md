# Homework 5.1 — CI environment configuration

This project uses Track B: three Docker Compose projects for Jenkins, SonarQube/PostgreSQL and Nexus. See [the architecture](docs/architecture-diagram.md), [infrastructure summary](docs/infrastructure-summary.md), and [service configuration](docs/service-configuration.md).

## Prerequisites

- Docker Engine and Docker Compose, with enough memory for all four containers.
- On the Linux Docker host, `vm.max_map_count` at least 524288 and `fs.file-max` at least 131072. The SonarQube service specifies its file and process limits in Compose. On Docker Desktop, configure the Linux kernel used by Docker; confirm the settings remain effective after a restart.
- Ports 8080, 9000 and 8081 available on localhost.
- A private password for PostgreSQL, stored outside version control.

## Start

From this directory, copy `sonarqube/.env.example` to `sonarqube/.env` and replace the example password with a strong random one. Do not commit the `.env` file.

On Windows with Docker Desktop, run `./start.ps1` in PowerShell after Docker Desktop is running. It reapplies the kernel setting before starting the projects, because this Docker Desktop installation resets the setting after WSL shuts down. The script does not change `.wslconfig`.

```sh
docker network create ci-net
docker compose -f jenkins/docker-compose.yml up -d --build
docker compose -f sonarqube/docker-compose.yml up -d
docker compose -f nexus/docker-compose.yml up -d
docker ps
```

If `ci-net` already exists, do not create it again. Wait until all four containers are healthy. Initial startup can take several minutes.

Open Jenkins at <http://localhost:8080>, SonarQube at <http://localhost:9000>, and Nexus at <http://localhost:8081>. Complete their initial setup using their respective setup instructions. Retrieve initial one-time Jenkins and Nexus passwords from the relevant container, then change them. Keep all passwords and tokens out of the repository.

Configure the two SonarQube projects, project analysis tokens, Jenkins tools and credentials, SonarQube server integration and webhook, and Nexus repositories and least-privilege CI user as described in [service configuration](docs/service-configuration.md). With webhook validation enabled, allow the private subnet of `ci-net` under SonarQube webhook settings; if that network is recreated, check whether its subnet changed. Create a Pipeline job containing `pipelines/integration-test.Jenkinsfile` and run it.

For a new installation:

1. Get the first-time passwords with `docker exec ci-jenkins cat /var/jenkins_home/secrets/initialAdminPassword` and `docker exec ci-nexus cat /nexus-data/admin.password`. Complete both setup wizards. In Nexus, accept the Community Edition EULA and disable anonymous access. In SonarQube, sign in initially as `admin` / `admin` and change the password.
2. In SonarQube create `mock-ecommerce-backend` and `mock-ecommerce-frontend`. Create project analysis tokens named `jenkins-backend` and `jenkins-frontend`; save them securely. Create a global webhook named `jenkins` pointing to `http://ci-jenkins:8080/sonarqube-webhook/`, and allow the subnet reported by `docker network inspect ci-net` in the webhook address settings.
3. In Nexus ensure `maven-releases` and `raw-releases` are hosted repositories with redeployment disabled; `maven-snapshots` and `raw-snapshots` are hosted repositories with redeployment allowed. The `maven-public` group must contain the two Maven hosted repositories and `maven-central`. Create a CI user with a custom role limited to read/browse/add/edit on the hosted repositories and read/browse on the group and proxy.
4. In Jenkins credentials, add the two SonarQube tokens as secret text with IDs `sonarqube-token-backend` and `sonarqube-token-frontend`. Add the Nexus CI username/password with ID `nexus-credentials`. Configure the server named `SonarQube` with URL `http://ci-sonarqube:9000`. Configure JDK 21, Maven, NodeJS, and SonarScanner tools using names `JDK21`, `Maven`, `NodeJS`, and `SonarScanner`.
5. In Jenkins create a Pipeline job named `integration-test`, use the repository's Jenkinsfile as its pipeline script, and run it. The analysis stage intentionally analyzes a small generated JavaScript file to verify integration; it does not represent an analysis of the e-commerce application.

## Verify and stop

Check container health, published ports and network membership with `docker ps`, `docker network inspect ci-net`, and `docker inspect ci-postgres`. PostgreSQL must have no host port mapping and must be attached only to its private network. Confirm the test pipeline, SonarQube analysis and Nexus upload. Restart the three Compose projects and verify configuration and data remain present.

Stop without removing named volumes:

```sh
docker compose -f jenkins/docker-compose.yml stop
docker compose -f sonarqube/docker-compose.yml stop
docker compose -f nexus/docker-compose.yml stop
```

The Jenkins Docker socket mount grants jobs powerful control over the Docker host. Use this environment only for trusted jobs on the local workstation.
