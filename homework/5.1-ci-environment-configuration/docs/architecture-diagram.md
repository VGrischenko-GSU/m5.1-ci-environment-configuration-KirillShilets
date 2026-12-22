# CI environment architecture

```text
Browser on workstation (localhost)
  | :8080                 | :9000                 | :8081
  v                       v                       v
Jenkins --------------- SonarQube                Nexus
  |      ci-net           |                        ^
  +-----------------------|------------------------+
  Docker socket           | sonarqube-net (internal)
                          v
                       PostgreSQL
                       (no host port)
```

The three applications use separate Compose projects and persistent named volumes. Jenkins sends analyses to SonarQube and uploads artifacts to Nexus. SonarQube sends webhooks to Jenkins. PostgreSQL joins only the private SonarQube network.
