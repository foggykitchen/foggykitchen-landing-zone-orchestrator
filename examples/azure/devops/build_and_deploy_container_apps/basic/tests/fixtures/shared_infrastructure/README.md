# Shared infrastructure plan fixture

The four symlinks load the production pattern up to the pipeline registration boundary. OpenTofu mocks generate arbitrary strings for computed endpoint IDs, while the pipeline requires a UUID. This fixture plans the actual WIF connection, group, permissions inputs and runtime resources. A second plan exercises the full example with typed DevOps outputs and verifies the pipeline grants.
