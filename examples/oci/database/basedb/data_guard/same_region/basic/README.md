# OCI BaseDB Data Guard — Same Region — Basic Example

**Live access and redo apply verified in Frankfurt on 2026-12-17.** Both DB systems were available. The private validation VM reached the primary PDB and the mounted standby CDB through their Oracle Net listeners. See [live verification](#live-verification-in-frankfurt-on-2026-12-17). Target release: orchestrator v2.4.0. On 2026-12-15 in Frankfurt, the initial deployment created the network, client, Bastion and Managed SSH session. OCI rejected the primary DB launch because the DB subnet could not reach Object Storage.

One existing compartment, one OCI region and one VCN contain two private subnets, a private Oracle Linux 9 validation host, OCI Bastion Service and a PRIMARY/physical STANDBY BaseDB pair. OpenTofu >= 1.11.0; example OCI provider 9.12.1. Existing [single-primary private access](../../../private_access/basic/README.md) behavior is unchanged.

## Architecture Overview

The Frankfurt configuration follows the [tested BaseDB module example 02](https://github.com/foggykitchen/terraform-oci-fk-basedb/tree/v0.2.1/examples/02_same_region_data_guard). Use database version `23.26.4.0.0` from the supplied tfvars example and OCI provider `9.12.1`. Both DB systems and the validation VM have private addresses. The operator reaches the client through OCI Bastion Managed SSH.

```mermaid
flowchart LR
    operator[Allow-listed operator] --> bastion[fkbasedbdgbastion]
    subgraph vcn["Private VCN · 10.30.0.0/16"]
        subgraph clients["Client subnet · 10.30.0.0/24"]
            ep[Bastion endpoint] -->|SSH 22| client[fk-basedb-dg-client · AD-3]
        end
        subgraph db["DB subnet · 10.30.1.0/24"]
            primary[fk-basedb-dg-primary · AD-3 / FD-1] -->|ASYNC redo 1521| standby[fk-basedb-dg-standby · AD-1 / FD-2]
        end
        client -->|SSH 22 and SQL*Net 1521| primary
        client -->|SSH 22 and listener 1521| standby
    end
    bastion --> ep
```

**Figure 1.** Private access and database placement for the reference-aligned Frankfurt deployment. Regional OCI service traffic uses the Service Gateway. Other outbound HTTPS uses NAT.

| Component | Default |
| --- | --- |
| VCN | `10.30.0.0/16`, DNS label `fkbasedbdg` |
| Private client subnet | `10.30.0.0/24`, DNS label `client`; host and Bastion endpoint |
| Private DB subnet | `10.30.1.0/24`, DNS label `database`; both DB systems |
| Client | `fk-basedb-dg-client`, OL9, VM.Standard.E4.Flex, 1 OCPU / 8 GB |
| Bastion | `fkbasedbdgbastion`, one optional Managed SSH session to the client |
| Primary / standby | `fk-basedb-dg-primary` / `fk-basedb-dg-standby`, hostnames `fkprimary` / `fkstandby` |
| Database / PDB | `FOGGYDB` / `FKPDB1`; explicit regional database version |
| DB systems | Two single-node VM.BaseDB.x86 systems, ECPU 4 each, Enterprise Edition, LICENSE_INCLUDED; primary data storage 256 GB |
| Data Guard | MAXIMUM_PERFORMANCE / ASYNC, Active Data Guard disabled |

NAT and Service Gateway are routed from the private subnets. Security lists are empty for DBs; the client list allows only TCP/22 egress inside the client subnet for the service-managed Bastion endpoint. Both exclude default security lists and prohibit public IPs and Internet ingress. NSGs control workload traffic; routing alone does not grant egress.

## Why same-region Data Guard

Separate ADs protect against an AD failure; separate FDs in a single AD provide narrower infrastructure fault isolation. This is HA inside one region, not protection from regional loss. ASYNC transport can lose unshipped redo; this configuration does not promise zero data loss or automatic application failover. For cross-region DR, see the [blueprint Data Guard design at v0.8.3](https://github.com/foggykitchen/foggykitchen-landing-zone-blueprint/tree/v0.8.3/examples/oci/database/basedb/data_guard/cross_region) (Professional access).

In Frankfurt, the default primary uses AD-3 when available and the standby uses the next AD (AD-1 for the three-AD deployment). Other regions default to the first and next AD. A single AD uses distinct fault domains. Explicit `data.basedb.primary_ad` / `standby_ad` override discovery. Overriding only primary selects the next AD after it for standby. With one AD, FD1/FD2 are selected; `primary_fault_domain` / `standby_fault_domain` allow overrides. Same AD + same FD, invalid AD names and invalid FD labels are rejected.

## Traffic matrix

All TCP rules are stateful; established response traffic needs no separate rule.

| Initiator | Destination | Allowed traffic |
| --- | --- | --- |
| Allow-listed operator CIDR | OCI Bastion Service | Managed SSH, subject to IAM and session TTL |
| Bastion endpoint in client subnet | Client host | TCP/22; subnet list supplies endpoint egress, client NSG supplies ingress |
| Client subnet | DB subnet | TCP/22 for administration and TCP/1521 for database listeners |
| DB subnet | DB subnet | TCP/1521 in both directions for redo |
| Client and DB systems | IPv4 destinations | TCP/443 egress, regional services via SGW and other destinations via NAT |
| Any IPv4 source | Client and DB systems | ICMP type 3/code 4 for path MTU discovery |

The six stateful DB NSG rules allow TCP/22 and TCP/1521 from the client subnet, TCP/1521 ingress and egress within the DB subnet, outbound TCP/443 to 0.0.0.0/0, and inbound ICMP type 3/code 4 from 0.0.0.0/0 for path MTU discovery. The private routes send regional OCI services through the Service Gateway and other HTTPS traffic through NAT. The client NSG matches the five reference rules with one adaptation: SSH ingress uses the Bastion endpoint's private subnet as source. The operator's trusted public CIDR is enforced by Bastion. Both subnets exclude the default security list.

<details><summary>Architecture diagram from the first Frankfurt attempt (historical CIDRs and placement)</summary>

<img src="images/oci_basedb_data_guard_same_region_basic_architecture.jpg" alt="Earlier Frankfurt configuration" width="900"/>

**Figure 2.** Initial Frankfurt design, showing the subnet ranges and database placement used for the first deployment attempt.

</details>

**Frankfurt provisioning observation (2026-12-15).** With `auto_backup_enabled: false`, the first PRIMARY `LaunchDbSystem` returned HTTP 400, reporting that the subnet could not access Object Storage. The Service Gateway and route already existed. After adding stateful TCP/443 egress to `oci-fra-objectstorage`, OCI accepted the retry and the primary entered `PROVISIONING`. This check occurred before the Data Guard association was requested.

The retry ended after about 65 minutes. OCI reported `FAILED` for the primary DB system, its node and the create work request. The last provisioning message was “Configuring DB system compute resources”, followed by “Cleaning up” and a generic launch error. OpenTofu recorded the DB system as tainted. Standby creation did not start. The failure did not identify a blocked endpoint or establish a root cause. The failed primary was terminated and the remaining landing zone destroyed. OCI confirmed the DB system, client and boot volume terminated, and the Terraform state contained zero managed resources.

**Reference-aligned plan (2026-12-15).** The Frankfurt plan using OCI 9.12.1 selected AD-3/FD-1 for PRIMARY and AD-1/FD-2 for STANDBY, with `23.26.4.0.0` Enterprise Edition, a private E4 client and eleven NSG rules. OpenTofu reported `30 to add, 0 to change, 0 to destroy`. The live results below are from the subsequent deployment on December 17.

The association requests a physical standby for the primary database ID. The payload supplies no backup OCID or bucket. Whether the managed service internally stages a backup in regional Object Storage to seed this standby is unverified. Oracle also documents a manual BaseDB procedure that duplicates the active primary over the network. Ongoing redo transport uses TCP/1521 between the DB systems. See [managed BaseDB Data Guard](https://docs.oracle.com/en/cloud/paas/base-database/guide/dg-about.html) and [Oracle's manual standby procedure](https://docs.oracle.com/en/cloud/paas/base-database/guide/dg-dbcli.html).

## Files and pinned modules

- [Payload](landing-zone.yaml), [wrapper](main.tf), [variables](variables.tf), [providers](providers.tf), [versions](versions.tf), [outputs](outputs.tf), [input template](terraform.tfvars.example).
- [Pattern](../../../../../../../patterns/oci/basedb_data_guard_same_region/README.md), [payload contract](../../../../../../../docs/payload-contract.md#oci-basedb-data-guard-same-region), [plan-only tests](tests/oci9.tftest.hcl).

| Module | Tag |
| --- | --- |
| VCN | v0.3.0 |
| NSG | v0.2.0 |
| Compute | v0.3.0 |
| Bastion Service | v0.2.0 |
| BaseDB (PRIMARY and STANDBY) | v0.2.1 |

Both BaseDB instances map `providers = { oci = oci, oci.target = oci }`. The association creates the standby DB system; there is no second independently managed `oci_database_db_system`. OCI inherits database name/version/edition, SSH keys, storage and TDE key from primary. CMK arguments are never passed to STANDBY.

## Requirements and costs

Use a subscribed workload region, existing compartment, scoped Database/Data Guard, networking, compute/volume and Bastion/session IAM, AD/image inspection and target database/node/VNIC/PDB read permissions. Verify capacity and service limits for two EE systems, their ADs/FDs, VM.BaseDB.x86 and the explicit database version (the example mentions 23.26.4.0.0; verify availability). The provider does not configure tenancy subscriptions or grant IAM. Same-region Data Guard requires the same VCN and matching database versions/editions; see [Oracle prerequisites and placement](https://docs.oracle.com/en/cloud/paas/base-database/guide/dg-about.html).

**Paid resources: 2× Enterprise Edition BaseDB + one small VM + NAT and storage/network usage.** BaseDB has no Free Tier. Defaults use 4 ECPUs per system and LICENSE_INCLUDED; review BYOL entitlement before changing license model. No prices or provisioning-time estimates are claimed. Backups are disabled by default; this lab baseline is not a production backup policy. Protect SYS credentials and generated SSH private keys in an encrypted, access-controlled state backend. Saved plans can also contain secrets.

## Optional CMK — not live-tested with Data Guard

The commented `data.basedb.encryption` object reuses the private-access contract: `vault_id` and `kms_key_id` must be both absent/null or both set; optional `kms_key_version_id` requires the pair and must be nonempty. Use an existing ACTIVE regional Vault and ENABLED AES-256 key, with external IAM effective for **both DB systems** before creation. Only PRIMARY receives these inputs; the same-region standby inherits the primary key. This design does not need cross-region key replication or a VPV for replication. It creates no Vault, key, key version, dynamic group or policy, and never reads Vault secrets.

Oracle documents [Data Guard with OCI Vault](https://docs.oracle.com/en/cloud/paas/base-database/guide/dg-about.html). The existing-key IAM recipe is [BaseDB v0.2.1 example 04](https://github.com/foggykitchen/terraform-oci-fk-basedb/blob/v0.2.1/examples/04_single_primary_with_cmk/iam.tf), whose single-primary live evidence is **not** Data Guard validation. Externally administered statements, scoped to the existing group/key/Vault:

```text
Allow dynamic-group id <db_nodes_dynamic_group_ocid> to use vaults in compartment id <vault_compartment_ocid> where target.vault.id = '<vault_ocid>'
Allow dynamic-group id <db_nodes_dynamic_group_ocid> to manage keys in compartment id <key_compartment_ocid> where target.key.id = '<key_ocid>'
```

The dynamic group must cover all intended primary and standby nodes without granting unrelated workloads access. Allow IAM propagation; missing effective IAM causes creation failure. No grant to read secrets is needed by this pattern. See [Oracle key prerequisites](https://docs.oracle.com/en/cloud/paas/base-database/guide/key-about.html). The SYS/TDE wallet passwords must match between systems; the same sensitive runtime password is passed to both.

CMK + Data Guard, including both-node IAM, Vault endpoint reachability with these routes and NSGs, key operations and lifecycle behavior, remains **UNVERIFIED / not live-tested**. Leave CMK disabled until these prerequisites have been reviewed. Adding or changing any CMK field on an existing DB system forces replacement; these inputs are not an in-place migration or rotation workflow.

## Deployment procedure

The following is an operator procedure for a **later separately approved** deployment. Installing modules and mocked testing does not authorize cloud provisioning.

```bash
cp terraform.tfvars.example terraform.tfvars
# Edit API authentication, existing compartment, region and database version placeholders.
# Bash: supply secrets at runtime; do not put them in YAML or tfvars.
read -r -s -p 'Shared BaseDB SYS password: ' TF_VAR_basedb_admin_password; echo
export TF_VAR_basedb_admin_password
read -r -p 'Trusted operator IPv4 CIDR (prefer /32): ' TF_VAR_operator_client_cidr
export TF_VAR_operator_client_cidr
tofu init
tofu validate
# Only after approval to access the tenancy:
tofu plan -out=reviewed.tfplan
# Only after separate approval of billable creation:
tofu apply reviewed.tfplan
```

`admin_ssh_public_key = ""` generates a lab RSA key held in sensitive state; supplying an existing key avoids this. Never copy a private key to the client. A 600-second mocked-in-tests wait allows the Bastion plugin to start, but is not a readiness probe; confirm actual RUNNING before relying on Managed SSH. Use `access.bastion.create_session: false` to stage session creation explicitly if needed, then review the later session plan. The default session lasts one hour and can expire independently of the VM.

## Live verification in Frankfurt on 2026-12-17

The deployment's original Managed SSH session had expired. A fresh one-hour session named `fk-basedb-dg-client-validation` on `fkbasedbdgbastion` reached the OL9 client as `opc`. On the client, `cloud-init status` returned `done`. The client resolved both database hostnames with `getent hosts` and connected to both private listeners.

| Check from the private VM | Observed result |
| --- | --- |
| `fkprimary.database.fkbasedbdg.oraclevcn.com` | Resolved to `10.30.1.162`. Ncat connected on TCP/1521 and TCP/22. |
| `fkstandby.database.fkbasedbdg.oraclevcn.com` | Resolved to `10.30.1.90`. Ncat connected on TCP/1521 and TCP/22. |
| SQL*Plus as SYSTEM over TCP/1521 to the primary PDB service | `select sys_context('USERENV','CON_NAME'), 1 from dual` returned `FKPDB1` and `1`. |
| SQL*Plus as SYSDBA over TCP/1521 to the standby CDB | Connecting with the standby output's `connection_strings[0].cdb_default` returned `PHYSICAL STANDBY / MOUNTED` from `v$database`. |

SQL*Plus ran from a temporary Oracle Instant Client directory on the VM. An earlier probe with python-oracledb Thin returned `DPY-3001` because the database required native network encryption or data integrity. The SQL*Plus checks succeeded with the deployed database settings.

For the node-level checks, SSH used the same private client as a jump host to each DB node. The SSH private key stayed on the operator workstation. Local SQL*Plus with OS authentication returned the following results.

| Database | Observed role and open mode | FKPDB1 |
| --- | --- | --- |
| `FOGGYDB_c43_fra` | `PRIMARY / READ WRITE` | `READ WRITE` |
| `FOGGYDB_skt_fra` | `PHYSICAL STANDBY / MOUNTED` | `MOUNTED` |

On standby, `v$managed_standby` showed `RFS RECEIVING` and `MRP0 APPLYING_LOG` for thread 1, sequence 8. Both transport lag and apply lag in `v$dataguard_stats` were `+00 00:00:00` at the reported datum time of 11:13:21 on December 17. This was a point-in-time observation during normal operation.

## OCI Console Verification

Captured in Frankfurt during live validation on December 17, 2026.

<img src="images/oci_basedb_data_guard_same_region_basic_oci_console1.jpg" alt="Frankfurt VCN details" width="900"/>

**Figure 3.** VCN `fk-oci-basedb-dg-same-region-dev-vcn` is Available with CIDR `10.30.0.0/16`.

<img src="images/oci_basedb_data_guard_same_region_basic_oci_console2.jpg" alt="Private regional subnets" width="900"/>

**Figure 4.** The client subnet (`10.30.0.0/24`) and database subnet (`10.30.1.0/24`) are both private and regional.

<img src="images/oci_basedb_data_guard_same_region_basic_oci_console3.jpg" alt="Private route table" width="900"/>

**Figure 5.** The default route targets the NAT Gateway. Traffic for regional Oracle services uses the Service Gateway.

<img src="images/oci_basedb_data_guard_same_region_basic_oci_console4.jpg" alt="Primary and standby DB systems" width="900"/>

**Figure 6.** Both DB systems are Available in Frankfurt, with the primary in AD-3 and the standby in AD-1.

<img src="images/oci_basedb_data_guard_same_region_basic_oci_console5.jpg" alt="Database NSG rules" width="900"/>

**Figure 7.** The six stateful rules allow client SSH and listener traffic, listener traffic within the DB subnet, outbound HTTPS and ingress ICMP type 3/code 4.

<img src="images/oci_basedb_data_guard_same_region_basic_oci_console6.jpg" alt="Primary DB system details" width="900"/>

**Figure 8.** Primary system `fk-basedb-dg-primary` runs Enterprise Edition on VM.BaseDB.x86 with 4 ECPUs and 256 GB of available data storage.

<img src="images/oci_basedb_data_guard_same_region_basic_oci_console7.jpg" alt="Standby DB system details" width="900"/>

**Figure 9.** Standby system `fk-basedb-dg-standby` uses the private DB subnet and listens on port 1521.

<img src="images/oci_basedb_data_guard_same_region_basic_oci_console8.jpg" alt="Data Guard association on standby" width="900"/>

**Figure 10.** The association identifies the primary peer and shows Maximum Performance protection, Async transport and zero seconds of apply lag at capture time.

<img src="images/oci_basedb_data_guard_same_region_basic_oci_console9.jpg" alt="Bastion endpoint in the private client subnet" width="900"/>

**Figure 11.** Bastion `fkbasedbdgbastion` is Active with a private endpoint in the client subnet.

<img src="images/oci_basedb_data_guard_same_region_basic_oci_console10.jpg" alt="Bastion plugin on the validation VM" width="900"/>

**Figure 12.** Oracle Cloud Agent reports the Bastion plugin Enabled and Running on `fk-basedb-dg-client`.

<img src="images/oci_basedb_data_guard_same_region_basic_oci_console11.jpg" alt="Primary pluggable database" width="900"/>

**Figure 13.** Pluggable database `FKPDB1` is Available within `FOGGYDB`.

<img src="images/oci_basedb_data_guard_same_region_basic_oci_console12.jpg" alt="Active Managed SSH session to the validation VM" width="900"/>

**Figure 14.** Managed SSH session `fk-basedb-dg-client-validation` is Active and targets `fk-basedb-dg-client` as `opc` on port 22.

## Verification procedure

On the operator workstation, read `primary`, `standby`, `data_guard`, `bastion`, `client_host`, `network` and `validation`. Use `bastion.session_ssh_command`, replacing key placeholders with your matching local key, to reach the client. Check the client cloud-init and Bastion plugin first. The private client subnet can reach DB nodes on TCP/22. Keep the private SSH key on the operator workstation.

On the client:

```bash
sudo cloud-init status --wait
nslookup <primary.fqdn>
nc -zv -w 10 <primary.fqdn> 1521
sqlplus -L /nolog
```

At the SQL*Plus prompt (replace the runtime placeholders; do not put the password in arguments):

```sql
CONNECT system@"//<primary.fqdn>:1521/<primary.pdb_service>"
-- Enter the password only at the prompt. SYSTEM is a lab login, not an app account.
WHENEVER OSERROR EXIT FAILURE
WHENEVER SQLERROR EXIT SQL.SQLCODE
select 1 from dual;
select database_role, open_mode from v$database;
EXIT
```

Require successful password authentication, result `1`, and PRIMARY / READ WRITE. If `primary.pdb_service` is null, wait for PDB metadata or inspect the intended PDB in OCI; do not guess a service. Multiple PDBs require selecting the intended `primary.pdb_connection_strings` entry. FQDN resolution and TCP reachability are separate checks, not SQL/DG acceptance.

For both systems, use an **authorized DBA connection to the CDB** from the client (not the PDB application service). A mounted standby needs a verified administrative/static listener service and SYSDBA authentication; derive that service through OCI/DBA tooling, not `standby.pdb_connection_strings`. The read-only metadata output does not promise that standby PDBs accept connections. Do not add a `standby.pdb_service` or enable ADG to make a check pass.

```sql
-- After sqlplus -L /nolog, connect using a verified CDB administrative service:
CONNECT sys@"//<db-private-host>:1521/<DBA_CDB_SERVICE>" AS SYSDBA
-- Password prompt only; run on primary and standby separately.
WHENEVER OSERROR EXIT FAILURE
WHENEVER SQLERROR EXIT SQL.SQLCODE
select systimestamp as checked_at from dual;
select database_role, open_mode from v$database;
select name, value, unit, time_computed, datum_time
from v$dataguard_stats where name in ('transport lag', 'apply lag');
select process, status, thread#, sequence#
from v$managed_standby order by process;
EXIT
```

Expect standby PHYSICAL STANDBY / MOUNTED, active MRP/RFS appropriate to the observation interval, and timestamped transport/apply observations. A point-in-time zero lag is not a guarantee. Queries follow the [blueprint DBA verification record](https://github.com/foggykitchen/foggykitchen-landing-zone-blueprint/blob/v0.8.3/examples/oci/database/basedb/data_guard/cross_region/README.md). From the managed client session, check the private SSH listener as well:

```bash
nc -zv -w 5 <primary.fqdn> 22
```

Expect a successful TCP handshake. Authenticate separately with an authorized key for any node administration. Confirm both DB systems and associations are AVAILABLE and the recorded roles match expected placement. On the operator workstation, run an approved `tofu plan -detailed-exitcode`; require exit 0 / no changes before accepting lifecycle stability. A post-deployment no-change plan was outside this access test.

## Cleanup

On December 17, 2026, the approved Frankfurt destroy completed in 42m02s with standby cleanup disabled. OpenTofu reported `0 added, 0 changed, 29 destroyed`. The final state contained zero managed resources. OCI reported both DB systems, the private client and its boot volume as TERMINATED. The Bastion was DELETED, the VCN lookup returned 404, and the backup lists for both database IDs were empty.

`data.data_guard.standby_cleanup = { enabled = false, oci_cli_profile = null }` has the same shape as the cross-region blueprint. The target region is always `cloud.workload_region`; it cannot point to another region. A supplied CLI profile must be nonempty. `standby.cleanup_enabled` reports configuration, **not** proof the hook is registered in state.

[BaseDB example 02 cleanup notes at v0.2.1](https://github.com/foggykitchen/terraform-oci-fk-basedb/blob/v0.2.1/examples/02_same_region_data_guard/README.md#-cleanup) record a successful single saved-plan cleanup on 2026-11-09: 27 resources removed in 40m3s, empty managed state and an OCI inventory audit. The opt-in hook was not needed for that historical same-region run; it remains **off by default** here. That evidence belongs to the upstream public-bastion example, not this new composition.

If opting in later, require Bash, OCI CLI, independent CLI authentication (provider API-key settings are not automatically CLI credentials), and permissions to read the standby DB system/database/association, terminate the DB system and read work requests in the workload region. `oci_cli_profile: null` uses externally configured default CLI authentication; it is not a bypass of these prerequisites. **Review and apply the opt-in with explicit approval before any destroy**, so the metadata/hook is persisted. Changing YAML immediately before a destroy-only run does not arm it. The hook verifies STANDBY and fails on errors; do not use it after role changes without review.

Before an approved cleanup, save protected inventory from `standby.db_system_id_for_cleanup`, `standby.region`, both database IDs and association IDs. Review the destroy plan, then execute only with separate destroy approval. Verify standby termination before primary cleanup where manual intervention is needed, and audit both DB systems, compute/boot/block volumes, networking and backups in the region afterward. Empty state alone is insufficient. The existing compartment and external Vault/key remain outside this state; preserve keys needed by retained backups. Never remove state entries to hide an orphan. See the [module cleanup guidance](https://github.com/foggykitchen/terraform-oci-fk-basedb/blob/v0.2.1/README.md#destroying-a-data-guard-standby).

## Offline validation and limits

On 2026-12-17, OpenTofu 1.11.6 reported **20 passed, 0 failed, 0 errored and 0 skipped** for this example's mocked plan tests. The additional `tests/check-plan.py` assertions passed for all five inspected plans: `default_topology`, `single_ad_distinct_fd`, `primary_ad_override`, `cmk_full_pair` and `cleanup_enabled`.

From the repository root:

```bash
python3 scripts/validate-examples.py --example examples/oci/database/basedb/data_guard/same_region/basic
tofu fmt -check -recursive
python3 scripts/check-module-refs.py
```

All test runs are `command = plan` with mocked OCI/TLS/time providers. They cover topology, exact DB NSG rules, placement/guardrails, edition/CIDR rejection, CMK, cleanup and exact output contracts. A read-only fixture symlinks the production primary output block to exercise PDB service extraction without provisioning dependencies. `tests/check-plan.py` checks actual planned child resources, including CMK on PRIMARY only and cleanup metadata. Fixture modules under `tests/` are excluded from deployable-example discovery.

**Remaining acceptance scope.** No switchover/failover automation, Active Data Guard, cross-region DR, schema bootstrap or app account is included. `role = PRIMARY/STANDBY` specifies creation, not an operational role transition. CMK+DG and a post-deployment no-change plan remain unverified in this composition. Historical upstream evidence is linked without attributing it to this PR.

---

[Same-region examples](../README.md) · [Data Guard examples](../../README.md) · [BaseDB examples](../../../README.md)

## 🪪 License

Licensed under the **Universal Permissive License (UPL), Version 1.0**. See [LICENSE](../../../../../../../LICENSE).

---

© 2026 [FoggyKitchen.com](https://foggykitchen.com) - Cloud. Code. Clarity.
