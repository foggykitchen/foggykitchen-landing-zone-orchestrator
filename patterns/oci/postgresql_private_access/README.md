# OCI PostgreSQL Private Access Pattern

Requires OCI provider **>= 9.12.1, < 10.0.0** and OpenTofu **>= 1.11.0**. See the [OCI provider migration guide](../../../docs/oci-provider-9-migration.md).

This pattern creates one private OCI Database with PostgreSQL system using [terraform-oci-fk-pg v0.2.0](https://github.com/foggykitchen/terraform-oci-fk-pg/tree/v0.2.0). Both examples use the same private client and OCI Bastion access path. See the [payload contract](../../../docs/payload-contract.md#oci-postgresql-private-access) and [design and IAM statements](../../../docs/design/oci-postgresql-private-access.md).

## Network Access

Supply a private IPv4 /16, a plan-known YAML template and non-secret substitutions. Pass exactly one existing OpenSSH public key separately as `admin_ssh_public_key`. The client and Managed SSH session share it. A ten-minute wait allows the Bastion plugin to register. The default session lasts one hour. Use a narrow operator allow-list. Keep IPv6 disabled. Only the client NSG can reach PostgreSQL on TCP 5432. The client can initiate HTTPS for packages and agent traffic. No public client or internet gateway is provisioned.

## Database Configuration

Supply a Vault secret ID and positive decimal version. The stack never reads secret contents or creates IAM grants. Protect state and outputs because they contain internal addresses and identifiers. Use the public CA, FQDN and verify-full for TLS.

**Choose `instance_count` at creation only.** Never use it to resize. Enable the reader endpoint for multiple nodes. With one node the reader routes to the writer and can accept writes. Grant database privileges independently.

## Outputs

The `postgresql_private_access` object groups the primary and optional reader endpoints, CA certificate, connection hint, system role, node count and instance IDs. It also exposes the DB system, client, Bastion and session IDs and the Managed SSH command. See [outputs.tf](outputs.tf).

## Operations

Get a separate costed owner GO for each live step, including reads. A manual `oci psql db-system failover` needs its own GO. Freeze applies and destroys during transitions. Confirm live node roles, reconnect to both endpoints with bounded retries, inspect a refresh-only plan and approve any refresh-only apply separately. Require a normal plan with exit 0 before resuming. Never use ignore_changes or state edits to bypass drift.

Close connections, review deletions, destroy the whole stack once, check empty state and inventory scheduled and PITR backups. Retention costs may continue. Report expiry as UNVERIFIED until observed.

## Examples

- [Single-node private access](../../../examples/oci/database/postgresql/private_access/basic/README.md)
- [Same-region high availability](../../../examples/oci/database/postgresql/high_availability/same_region/basic/README.md)

---

## 🪪 License

Licensed under the **Universal Permissive License (UPL), Version 1.0**.
See [LICENSE](../../../LICENSE) for details.

---

© 2026 [FoggyKitchen.com](https://foggykitchen.com) - Cloud. Code. Clarity.
