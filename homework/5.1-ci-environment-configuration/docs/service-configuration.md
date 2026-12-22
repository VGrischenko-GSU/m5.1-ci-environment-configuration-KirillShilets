# Service configuration

## Jenkins

The image includes Pipeline, Git, Docker Pipeline, Maven Integration, NodeJS, SonarQube Scanner, Nexus Artifact Uploader, Credentials Binding, and Configuration as Code plugins. The instance has an authenticated administrator `shilets`; anonymous read is disabled. Tools: `JDK21`, `Maven`, `NodeJS`, `SonarScanner`. Maven, Node.js and the scanner are installed automatically when first used.

The `SonarQube` server uses `http://ci-sonarqube:9000`. Credential IDs: `sonarqube-token-backend`, `sonarqube-token-frontend`, and `nexus-credentials`. Credential values are not stored in the repository.

## SonarQube

Projects: `mock-ecommerce-backend` and `mock-ecommerce-frontend`. Each uses a separate project analysis token. The global webhook targets `http://ci-jenkins:8080/sonarqube-webhook/`. The private subnet of `ci-net` is allowed in the SonarQube webhook validation settings so the webhook works if Jenkins receives a different address after restart. If `ci-net` is recreated with a different subnet, update this allowlist.

## Nexus

The Maven hosted repositories are `maven-releases` and `maven-snapshots`; `maven-public` groups these with `maven-central`. The raw hosted repositories are `raw-releases` and `raw-snapshots`. Release repositories disallow redeployment; snapshots allow it. The separate `jenkins` CI account uses a custom `jenkins-deploy` role with repository-specific privileges. Anonymous access is disabled.
