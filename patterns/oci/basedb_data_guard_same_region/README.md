# OCI BaseDB Data Guard — Same Region Pattern

**SQL access, redo apply and cleanup verified in Frankfurt on 2026-12-17.** Target orchestrator v2.4.0. Compose two single-node EE BaseDB systems in one existing compartment, region, VCN and private DB subnet, with a private OL9 validation host and OCI Bastion Managed SSH. No DRG/RPC, second region, public IP or IGW.

Use the [basic example](../../../examples/oci/database/basedb/data_guard/same_region/basic/README.md) and [payload contract](../../../docs/payload-contract.md#oci-basedb-data-guard-same-region).

| Module | Tag | Responsibility |
| --- | --- | --- |
| BaseDB | v0.2.1 | PRIMARY + physical STANDBY; same `oci` provider in both `oci.target` slots |
| VCN | v0.3.0 | Two private subnets, NAT/SGW routes, minimal security lists |
| NSG | v0.2.0 | Six DB rules and five client rules based on module example 02 |
| Compute | v0.3.0 | Private OL9 client, E4.Flex 1/8, Bastion plugin |
| Bastion Service | v0.2.0 | Client-only Managed SSH after a fixed 600-second allowance |

Reuse the v2.3.1 runtime-secret/template boundary: `payload_file`, nonsecret `payload_template_vars`, sensitive `basedb_admin_password` and separate `admin_ssh_public_key`. No password is rendered into YAML. The wrapper can generate a sensitive lab SSH key; state must be protected. No existing pattern code is changed.

In Frankfurt, the default primary uses AD-3 when available and the standby uses the next AD (AD-1 for the three-AD deployment). Other regions default to the first and next AD. A single AD uses distinct fault domains. Explicit primary/standby AD and FD overrides are validated. Same AD+FD is rejected. Standard Edition, non-ASYNC/MAXIMUM_PERFORMANCE modes and Active Data Guard are rejected. The association creates the standby; it inherits version/edition/SSH/storage/key from primary. Both use `oci.target = oci` and share the DB NSG/subnet.

The six stateful DB NSG rules allow TCP/22 and TCP/1521 from the client subnet, TCP/1521 ingress and egress within the DB subnet, outbound TCP/443 to 0.0.0.0/0, and inbound ICMP type 3/code 4 from 0.0.0.0/0 for path MTU discovery. The private routes send regional OCI services through the Service Gateway and other HTTPS traffic through NAT. Operator SSH enters through the named OCI Bastion Service. Its private endpoint uses the client subnet security list to reach the validation VM.

`data.basedb.encryption` is opt-in and PRIMARY-only: full Vault/key pair, optional version with pair. The same-region standby inherits the regional key; no cross-region replication/VPV is added. [Oracle documents DG with OCI Vault](https://docs.oracle.com/en/cloud/paas/base-database/guide/dg-about.html), but **CMK+DG is not live-tested** here. Existing-key IAM for both node identities follows [BaseDB example 04](https://github.com/foggykitchen/terraform-oci-fk-basedb/blob/v0.2.1/examples/04_single_primary_with_cmk/iam.tf). Vault reachability, key/service compatibility and IAM are UNVERIFIED for this composition; keep CMK off until reviewed. No Vault/key/IAM resources or secret reads. CMK changes force DB replacement.

`data.data_guard.standby_cleanup` accepts `{ enabled = false, oci_cli_profile = null }`; region derives from workload region. Default off: [upstream same-region cleanup](https://github.com/foggykitchen/terraform-oci-fk-basedb/blob/v0.2.1/examples/02_same_region_data_guard/README.md#-cleanup) succeeded in one run without this hook. Enabling requires independent Bash/OCI CLI credentials/permissions and an approved apply before destroy. A nonempty profile or externally configured default authentication is required operationally; static validation cannot test credentials. Verify actual standby termination and regional inventory. Existing compartment/external key remain unmanaged.

Outputs: `primary` (including FQDN and normalized PDB service), `standby` (MOUNTED, informational PDB map only; no PDB service), `data_guard`, `bastion`, `client_host`, `network`, `validation`. PDB parsing is shared with the test fixture via a relative symlink to `primary_outputs.tf`. CLI hints never include passwords; use quoted SQL*Plus Easy Connect and prompt authentication. SQL*Plus on the private client reached the mounted standby CDB as SYSDBA in the Frankfurt deployment.

No switchover automation, ADG or guaranteed zero data loss. See the example for costs (two paid EE DB systems), IAM, traffic matrix, placement, live SQL results and cleanup.

Licensed under the [UPL 1.0](../../../LICENSE).
