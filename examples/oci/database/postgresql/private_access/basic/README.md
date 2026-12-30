# OCI Database with PostgreSQL · Single-node private access

Test private access to one writer. The reader endpoint is disabled. Enabling it with one node routes connections to the writer and permits writes. Choose the node count at creation only. Never edit it to resize a running system.

## Architecture

[![Private Managed SSH client with a single PostgreSQL writer](images/oci_postgresql_private_access_basic_architecture.png)](images/oci_postgresql_private_access_basic_architecture.svg)

The operator reaches an Oracle Linux 9 client through Bastion Managed SSH. The DB accepts TCP 5432 only from the client NSG. Keep IPv6 off. HTTPS egress uses NAT or the Service Gateway. The Vault reference selects an existing secret version.

## Cost and prerequisites

Estimate USD 0.205/hour including the E4 client, shared storage and boot disk at 2026-12-29 rates. This is not a cap. Add actual DB VPUs, WAL, retained backups, transfer, Vault, taxes and cleanup time. State current cost and duration and obtain a fresh owner GO before **each** live operation, including reads, SQL, session access and cleanup.

Use OpenTofu 1.11+, OCI provider 9.12.1 through 9.x, jq, SSH and a sandbox compartment. Confirm regional PostgreSQL 16, E5 and E4 capacity, quotas and regional storage. Provide a private IPv4 /16, trusted operator /32 and one existing OpenSSH public key. Keep the matching private key local.

Prepare an administrator password in Vault and pin its positive numeric version. The provisioning group needs read vaults, read secret-family and manage postgres-db-systems plus network, compute, Bastion and related permissions. See [prerequisite statements and cost assumptions](../../../../../../docs/design/oci-postgresql-private-access.md). No IAM resources are created.

## Verification

**STATIC** · Mocked plans only. No deployment, runtime or cleanup evidence for this example. From this directory, before adding private inputs, run the following.

```sh
tofu fmt -check -recursive
tofu init -backend=false
tofu validate
log=$(mktemp)
tofu test -json -verbose > "$log" && python3 tests/check-plan.py "$log"
```

## Deployment

1. Copy terraform.tfvars.example to ignored terraform.tfvars. Replace placeholders privately. Supply the Vault identifier and version only. Protect state, logs and outputs.
2. With plan GO run `tofu plan` without saving a plan. Review the count, private routes, ACLs and costs. Stop on unexpected actions.
3. With apply GO run `time tofu apply`. Allow ten minutes for plugin registration. Verify ACTIVE status and placement for the single node with approved reads.
4. With separate GO run `tofu plan -detailed-exitcode`. Require exit 0. Investigate errors (1) or changes (2).

## Connect from the client

On the workstation, inspect the session command and endpoints privately. Transfer the public CA through the same SSH path.

```sh
umask 077
tofu output -json postgresql_private_access | jq '{session_ssh_command,primary_endpoint,reader_endpoint}'
tofu output -json postgresql_private_access | jq -er .ca_certificate > ca.pem
```

Use the returned Managed SSH command with the matching private key for both SSH hops. Verify host keys independently. To copy the CA, append `'cat > "$HOME/ca.pem"' < ca.pem` to that command. Then connect normally. On the client, check `psql --version` and install with `sudo dnf install postgresql` if needed.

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

## Cleanup

Exit psql and SSH, remove temporary CA copies and close any extra sessions. Review `tofu plan -destroy`. With separate GO run `time tofu destroy` once for the stack. Verify `tofu state list` is empty. With inventory GO check remaining network, compute, Bastion and database resources, then list scheduled and PITR backups by original system in the compartment. Record sizes, retention and charges. Label expiry UNVERIFIED unless observed. Leave the existing compartment, Vault and secret intact.
