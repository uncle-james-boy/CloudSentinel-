
## 2026-12-05 · LocalStack License Activation Failed (Exit Code 55)
- **Tried:** Starting LocalStack with `docker compose up -d` using the `latest` image.
- **Broke:** Container exited immediately with "License activation failed! No credentials were found."
- **Why:** LocalStack recently changed its licensing model, and the `latest` tag now defaults to checking for a Pro auth token.
- **Fix:** Downgraded the Docker image to a stable community version that does not enforce token checks for core features.
- **Learned:** Always pin specific versions of third-party tools in `docker-compose.yml`. Relying on `latest` can introduce unexpected breaking changes or licensing checks that disrupt local development.
