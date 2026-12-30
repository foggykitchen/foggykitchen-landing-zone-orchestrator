# OCI PostgreSQL private access

Choose [one node](../../../examples/oci/database/postgresql/private_access/basic/) or [same-region HA](../../../examples/oci/database/postgresql/high_availability/same_region/basic/). Both roots use a single pg v0.2.0 DB system. See the [payload contract](../../../docs/payload-contract.md#oci-postgresql-private-access) and [design and IAM statements](../../../docs/design/oci-postgresql-private-access.md).

Supply a private IPv4 /16, a plan-known YAML template and non-secret substitutions. Pass exactly one existing OpenSSH public key separately as `admin_ssh_public_key`. The client and Managed SSH session share it. A ten-minute wait allows the Bastion plugin to register. The default session lasts one hour. Use a narrow operator allow-list. Keep IPv6 disabled. Only the client NSG can reach PostgreSQL on TCP 5432. The client can initiate HTTPS for packages and agent traffic. No public client or internet gateway is provisioned.

Supply a Vault secret ID and positive decimal version. The stack never reads secret contents or creates IAM grants. Protect state and outputs because they contain internal addresses and identifiers. Use the public CA, FQDN and verify-full for TLS.

**Choose instance_count at creation only.** Never use it to resize. Enable the reader endpoint for multiple nodes. With one node the reader routes to the writer and can accept writes. Grant database privileges independently.

## Operations

Get a separate costed owner GO for each live step, including reads. A manual `oci psql db-system failover` needs its own GO. Freeze applies and destroys during transitions. Confirm live node roles, reconnect to both endpoints with bounded retries, inspect a refresh-only plan and approve any refresh-only apply separately. Require a normal plan with exit 0 before resuming. Never use ignore_changes or state edits to bypass drift.

Close connections, review deletions, destroy the whole stack once, check empty state and inventory scheduled and PITR backups. Retention costs may continue. Report expiry as UNVERIFIED until observed.
