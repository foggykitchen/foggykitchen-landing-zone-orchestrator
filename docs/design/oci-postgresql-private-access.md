# OCI PostgreSQL private access design

Sources below refer to [pg v0.2.0](https://github.com/foggykitchen/terraform-oci-fk-pg/tree/v0.2.0) at 1259187d6ee0f5f73bfafaaea37e27c71c9648c0. HA refers to [docs/design/ha-dr-v0.2.0.md](https://github.com/foggykitchen/terraform-oci-fk-pg/blob/v0.2.0/docs/design/ha-dr-v0.2.0.md#L85-L95) and lab refers to [examples/03_same_region_ha_replicas](https://github.com/foggykitchen/terraform-oci-fk-pg/tree/v0.2.0/examples/03_same_region_ha_replicas).

## D1 · Layout

Use patterns/oci/postgresql_private_access and two roots under examples/oci/database/postgresql, private_access/basic and high_availability/same_region/basic. This follows BaseDB's engine and scenario naming. Both create one system with the same dependencies, sized at creation (HA 89–92, lab postgresql.tf 1–17).

## D2 · Contract

Render data.postgresql with templatefile and yamldecode. Require display_name, db_version without fallback and admin_credentials. Forward shape, instance_ocpu_count, instance_memory_size_in_gbs, storage, optional configuration (overrides and admin_enabled_extensions such as vector), backup_policy, pitr_policy and maintenance_window_start. Default instance_count to 1 and reader_endpoint_enabled to false. Recommend true for multiple nodes (inputs.tf 11–29, 59–114, 129–144, 156–211, 225–252).

Exclude replica_of because it creates a separate standby, replication because it governs cross-system RPO and can block writes, instances_details because changes replace the system and primary_db_endpoint_private_ip because changing a fixed IP also replaces it. Let OCI assign addresses (inputs.tf 53–57, 236–275).

## D3 · Credentials

Use username, password_secret_id and password_secret_version only. Both identifiers are non-secret. Pass the existing Vault OCID and explicit positive decimal version as strings. Never fetch the value. Plaintext persists in state (inputs.tf 95–121, main.tf 85–94).

## D4 · External IAM

Keep IAM with the compartment owner as for BaseDB CMK. No policy module or home provider alias. In addition to regional network, compute, Bastion, configuration and work request permissions, arrange the following in the applicable compartments (lab policy.tf 1–12, HA 66–68).

```text
Allow group id <group> to read vaults in compartment id <vault-compartment>
Allow group id <group> to read secret-family in compartment id <secret-compartment>
Allow group id <group> to manage postgres-db-systems in compartment id <db-compartment>
```

Limit group membership because secret-family read grants access to contents.

## D5 · Private routes

Own an IPv4 VCN with NAT and Service Gateway, no IGW, public IPs or global ingress. Keep IPv6 off on the DB subnet. Allow only client NSG → DB TCP 5432, client egress to DB subnet on 5432 and HTTPS for packages. Isolate the Bastion endpoint in a dedicated subnet with only TCP 22 to the client subnet and corresponding client ingress. This avoids coupling client creation to its Managed SSH session. Require one runtime public key, nonempty IPv4 operator CIDRs without /0 and 1800–10800 seconds TTL (inputs.tf 37–51, lab nsgs.tf 1–23, HA 51, BaseDB main.tf guardrails).

## D6 · Validation

Require whole count 1–8, version 14–17 and both Vault identifiers. Delegate Flex ratios and sizing to pg. A single-node reader points to the writer, so never rely on it for authorization (inputs.tf 21–29, 59–82, 103–113, 225–252, HA 24).

## D7 · Output

postgresql_private_access returns db_system_id, primary_endpoint and nullable reader_endpoint (fqdn, ip_address, port), public ca_certificate, password-free verify-full connection_hint, system_role, primary_instance_id, replica_instance_ids, instance_count, Bastion, session and client IDs and SSH command. Keep private keys outside the stack (outputs.tf 1–5, 31–69, lab README.md 78–80).

## D8 · Operations

Count is creation-only here. Count alone cannot express the service patch operation (HA 17–20). Separately approve manual `oci psql db-system failover`. Freeze applies and destroys during transition. Verify live IDs, reconnect to both endpoints with bounded retries, inspect refresh-only changes, approve a refresh-only apply if needed and require normal plan exit 0. No ignore_changes or state edits. Close sessions, destroy one stack, confirm empty state and inventory retained backups.

Upstream RUNTIME only, 2026-12-30 (lab README.md 84–95, 160, 210–261, 347–348). Reader writes returned 25006. AD-2 → AD-1 preserved the marker, with a write at about 22.6 seconds. Reader connections intermittently failed. Two role outputs needed refresh before exit 0. Destroy removed 18 resources in 6m01s and left two 1 GB PITR backups.

## D9 · Placement

Regional storage spread three nodes over three ADs in the lab (HA 29, 95). [Oracle HA](https://docs.oracle.com/en-us/iaas/Content/postgresql/high-availability.htm) documents fault-domain separation for AD-local placement (VERIFIED). In a one-AD region exact assignments and regional profile availability are UNVERIFIED. Fault domains cannot protect against AD loss. No separate AD knob. For AD-local storage use storage.availability_domain with is_regionally_durable false (inputs.tf 84–93).

## D10 · Estimate

HA V10 lines 70–83, public USD PAYG on 2026-12-29. Each E5 node at 1 OCPU and 16 GB costs about $0.160/h. With 50 GB shared storage and one E4 1 OCPU/8 GB client with a 50 GB boot disk, estimate $0.205/h single or $0.525/h HA. This is not a cap. Add actual DB VPUs, WAL, retained backups, transfer, Vault, taxes and cleanup time. Reprice before each live GO.
