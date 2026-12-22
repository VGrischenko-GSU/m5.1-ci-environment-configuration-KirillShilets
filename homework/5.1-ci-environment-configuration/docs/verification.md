# Verification record

- All four containers reported `healthy` after restarting their Compose projects.
- PostgreSQL had no published host port. Connections from the host to `127.0.0.1:5432` and from Jenkins to the database's private IP were unsuccessful.
- Jenkins retained the `integration-test` job and the administrator account after restart.
- SonarQube retained both configured projects. A Jenkins smoke analysis of one sample JavaScript file succeeded, Quality Gate returned `OK`, and SonarQube recorded a successful webhook delivery with HTTP 200.
- Nexus retained all five required repositories and the CI role and user after restart.
- Docker execution from the Jenkins pipeline succeeded. Maven and Node.js were installed through Jenkins tool configuration.
- After the administrator accepted the Nexus Community Edition license, Jenkins builds 5, 7 and 8 completed successfully, including authenticated upload and download of a test artifact in `raw-snapshots`. Build 7 ran after anonymous Nexus access was disabled and the SonarQube webhook allowlist was updated for the `ci-net` subnet; build 8 ran after executing `start.ps1`.
- After stopping Docker Desktop and shutting down WSL, all four containers started again and the persistent application data remained. Docker Desktop reset `vm.max_map_count` to 262144 even when the kernel command line specified 524288; the required value was reapplied manually. The Windows `start.ps1` script reapplies it for subsequent starts. A full Windows reboot has not been tested.
- Screenshots of Docker Desktop, the three web interfaces, the successful Jenkins build, pipeline steps, and the `docker network inspect ci-net` command are included in `screenshots/`. Docker container and network inspection output is also included as `screenshots/docker-verification.txt`.
