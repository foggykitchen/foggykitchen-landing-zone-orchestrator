# OCI PostgreSQL Private Access — Basic Example

Requires OCI provider **>= 9.12.1, < 10.0.0** and OpenTofu **>= 1.11.0**. See the [OCI provider migration guide](../../../../../../docs/oci-provider-9-migration.md).

Verify the server certificate and connect to PostgreSQL over a private network. This example uses an existing compartment and the shared `postgresql_private_access` pattern introduced in [v2.6.0](../../../../../../docs/release-v2.6.0.md).

## Architecture Overview

<a href="images/oci_postgresql_private_access_basic_architecture.svg"><img src="images/oci_postgresql_private_access_basic_architecture.png" alt="Private Managed SSH client with a single PostgreSQL writer" width="900"/></a>

**Figure 1.** OCI Bastion provides Managed SSH access to the private Oracle Linux client. One private PostgreSQL writer serves the validation client. The reader endpoint is disabled.

## What This Example Deploys

| Component | Default |
| --- | --- |
| VCN | Three private IPv4 subnets for the Bastion endpoint, client and DB system |
| Routing | One private route table, a NAT Gateway and a Service Gateway |
| Access | OCI Bastion and a one-hour Managed SSH session to the client |
| Validation host | Oracle Linux 9 on `VM.Standard.E4.Flex`, 1 OCPU and 8 GB RAM |
| DB system | PostgreSQL 16, 1 writer, regional storage |
| Per-node capacity | `PostgreSQL.VM.Standard.E5.Flex`, 1 OCPU and 16 GB RAM |

**Choose `instance_count` at creation only.** Never use it to resize an existing system. If you enable the reader endpoint with one node, it routes to the writer and can accept writes. Use database privileges to enforce read-only access.

### Network Access

| Source | Destination | Protocol | Control |
| --- | --- | --- | --- |
| Allow-listed operator | OCI Bastion | SSH | Operator CIDR, session lifetime and IAM |
| Bastion endpoint subnet | Client | TCP/22 | Endpoint security list and client NSG |
| Client | PostgreSQL | TCP/5432 | Client egress to the DB subnet and DB ingress from the client NSG |
| Client | Regional OCI services and package repositories | TCP/443 | Client NSG, Service Gateway and NAT Gateway |

Keep IPv6 disabled. All three subnets exclude the default security list and prohibit public IPs. The stack creates no Internet Gateway. The existing Vault secret is referenced by ID and version.

## Pattern

- [`patterns/oci/postgresql_private_access`](../../../../../../patterns/oci/postgresql_private_access/README.md)
- [Payload contract](../../../../../../docs/payload-contract.md#oci-postgresql-private-access)
- [PostgreSQL module v0.2.0](https://github.com/foggykitchen/terraform-oci-fk-pg/tree/v0.2.0)

## Files

| File | Purpose |
| --- | --- |
| [landing-zone.yaml](landing-zone.yaml) | Topology, DB settings and module versions |
| [main.tf](main.tf) | Pattern invocation and runtime SSH key |
| [providers.tf](providers.tf) and [versions.tf](versions.tf) | OCI authentication, workload region and provider constraints |
| [variables.tf](variables.tf) and [terraform.tfvars.example](terraform.tfvars.example) | Inputs and placeholder values |
| [outputs.tf](outputs.tf) | Endpoints, CA certificate, node IDs and Bastion session details |
| [tests/oci9.tftest.hcl](tests/oci9.tftest.hcl) and [tests/check-plan.py](tests/check-plan.py) | Mocked plans, input guardrails and resource checks |

## Requirements

- Git, OpenSSH, jq and a sandbox compartment with capacity for PostgreSQL 16, regional storage and the E5 and E4 shapes.
- A private IPv4 `/16`, a trusted operator `/32` and one OpenSSH public key. Keep the matching private key local.
- An existing Vault secret containing the administrator password. Pin a positive numeric version.
- Permissions to read vaults and secret-family, manage postgres-db-systems and provision the network, client and Bastion. See the [IAM statements](../../../../../../docs/design/oci-postgresql-private-access.md#d4--external-iam). The stack creates no IAM grants.

## Costs

Estimate USD 0.205/hour including the E4 client, shared storage and boot disk at 2026-12-29 rates. This is not a cap. Add actual DB VPUs, WAL, retained backups, transfer, Vault, taxes and cleanup time. State current cost and duration and obtain a fresh owner GO before **each** live operation, including reads, SQL, session access and cleanup.

## Plan-only Regression Checks

Run these checks from this directory before adding private inputs.

```sh
tofu fmt -check -recursive
tofu init -backend=false
tofu validate
log=$(mktemp)
tofu test -json -verbose > "$log" && python3 tests/check-plan.py "$log"
```

## Deploy

Run `tofu init` from this example directory if you skipped the plan-only checks.

1. Copy [terraform.tfvars.example](terraform.tfvars.example) to the ignored `terraform.tfvars` file. Replace placeholders privately. Supply the Vault identifier and version only. Protect state, logs and outputs.
2. With plan GO run `tofu plan` without saving a plan. Review the count, private routes, ACLs and costs. Stop on unexpected actions.
3. With apply GO run `time tofu apply`. Allow ten minutes for plugin registration. Verify ACTIVE status and placement for the single node with approved reads.
4. With separate GO run `tofu plan -detailed-exitcode`. Require exit 0. Investigate errors (1) or changes (2).

## Validation Flow

### Managed SSH

On the workstation, inspect the session command and endpoints privately. Transfer the public CA through the same SSH path.

```sh
umask 077
tofu output -json postgresql_private_access | jq '{session_ssh_command,primary_endpoint,reader_endpoint}'
tofu output -json postgresql_private_access | jq -er .ca_certificate > ca.pem
```

Use the returned Managed SSH command with the matching private key for both SSH hops. Verify host keys independently. To copy the CA, append `'cat > "$HOME/ca.pem"' < ca.pem` to that command. Then connect normally. On the client, check `psql --version` and install with `sudo dnf install postgresql` if needed.

### PostgreSQL Connection

Use the output FQDN and port. Access the chosen Vault version via an approved secure interface. Enter the password only at the hidden psql prompt. Never echo it or put it in a URI, command, file or environment variable.

```sh
export PGUSER=fkadmin PGDATABASE=postgres PGSSLMODE=verify-full
export PGSSLROOTCERT="$HOME/ca.pem" PGCONNECT_TIMEOUT=12
psql -X -W -h '<primary-fqdn>' -p '<primary-port>'
```

```sql
\conninfo
SELECT ssl, version FROM pg_stat_ssl WHERE pid = pg_backend_pid();
SELECT pg_is_in_recovery();
```

Require TLS and recovery false on the primary.

## Validation Result

**STATIC** · OpenTofu 1.11.6 passed all six mocked tests and the plan checks with OCI providers 9.12.1 and 9.16.0. The topology plan contained 21 managed resources.

The single-node example has only been checked with mock providers. Deployment, SQL access and cleanup remain unverified.

## Destroy

1. Exit psql and SSH, remove temporary CA copies and close any extra sessions.
2. Review `tofu plan -destroy`. With a separate GO run `time tofu destroy` once for the stack.
3. Verify that `tofu state list` is empty. With inventory GO check for remaining network, compute, Bastion and database resources.
4. Inventory scheduled and PITR backups by original system in the compartment. Record sizes, retention and charges. Label expiry UNVERIFIED unless observed. Leave the existing compartment, Vault and secret intact.

## Notes

### Security

Keep state, plans and connection details private. The `postgresql_private_access` output includes a public CA and a password-free connection hint. Enter the password only at the protected psql prompt.

### Next Steps

[Private access examples](../README.md) · [PostgreSQL examples](../../README.md) · [Same-region HA](../../high_availability/same_region/basic/README.md)

---

## 🪪 License

Licensed under the **Universal Permissive License (UPL), Version 1.0**.
See [LICENSE](../../../../../../LICENSE) for details.

---

© 2026 [FoggyKitchen.com](https://foggykitchen.com) - Cloud. Code. Clarity.
