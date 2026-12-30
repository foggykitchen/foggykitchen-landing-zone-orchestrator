# v2.6.0 draft · OCI Database with PostgreSQL

One [private access pattern](../patterns/oci/postgresql_private_access/) supports [one node](../examples/oci/database/postgresql/private_access/basic/) and [three-node same-region HA](../examples/oci/database/postgresql/high_availability/same_region/basic/). Both use pg v0.2.0, an existing versioned Vault reference, external IAM, private IPv4 networking and a Managed SSH client. Existing stacks require no migration.

Choose node count at creation. The HA example adds a reader endpoint, SQL probes and a manual failover drill requiring separate approval. Reconnect to both endpoints and inspect drift before resuming changes. The single-node example leaves the reader off because it would route to the writer.

## Verification · 2026-12-30

| Scope | Evidence | Result |
| --- | --- | --- |
| Single node | STATIC | OCI 9.12.1 and 9.16.0, six mocked plans passed on each |
| Same-region HA | STATIC | OCI 9.12.1 and 9.16.0, six mocked plans passed on each |
| Existing examples | STATIC | 29 unchanged roots passed scripts/validate-examples.py |
| Module references | STATIC | 52 modules, zero errors in pinned and latest checks |

OpenTofu 1.11.6 passed formatting, backend-disabled initialization, validation, mock tests and plan inspection. Both topology mocks contained 21 managed resources, including the guardrail and plugin wait. No live plan count, DEPLOYED or RUNTIME evidence is claimed. [Upstream experiments and design decisions](design/oci-postgresql-private-access.md) are separate.

## Cost and cleanup

Estimated USD 0.205/h single or 0.525/h HA including the client at 2026-12-29 rates. This is not a cap. Add actual DB VPUs, WAL, retained backups, transfer, Vault, taxes and cleanup time. Reprice and obtain owner GO per live operation. Destroy once, check state and inventory retained backups. Expiry remains UNVERIFIED until observed.
