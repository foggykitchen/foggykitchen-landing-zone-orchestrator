# Changelog

## v2.6.0 — 2026-12-30

- Add one private OCI PostgreSQL pattern and single-node and same-region HA examples with Vault references, Managed SSH and mocked plan checks. [Draft release notes](docs/release-v2.6.0.md).

## v2.5.2 — 2026-12-23

- Update both Azure Functions patterns to `terraform-az-fk-function` v0.2.2 and restore the latest module pin check. [Release notes](docs/release-v2.5.2.md).

## v2.5.1 — 2026-12-22

- Declare one Consumption workload profile and select it on the app. Plans before and after pipeline run #11 both returned exit 0. [Release notes](docs/release-v2.5.1.md).
- Add a dedicated Azure Blob state bootstrap to the Container Apps example and document state migration and teardown.
- Record run #10, digest and HTTPS verification, six deployment screenshots and complete cleanup. Run #10 exposed drift in two Consumption profile settings. [Verification record](examples/azure/devops/build_and_deploy_container_apps/basic/README.md#-verification).

## v2.5.0 — 2026-12-22

- Add the [Azure DevOps Container Apps example](examples/azure/devops/build_and_deploy_container_apps/basic/README.md) and flat pattern for Microsoft-hosted build and digest deployment. Static verification only. [Release notes](docs/release-v2.5.0.md).

## v2.4.0 — 2026-12-17

### Added

- Same-region OCI BaseDB Data Guard pattern and basic example: private PRIMARY/STANDBY EE systems, AD/FD separation, client-only Bastion Managed SSH, example 02 DB/client rules and Frankfurt AD-3/AD-1 placement, NAT/Service Gateway and no public IPs/IGW.
- Optional existing PRIMARY CMK (external IAM required; not live-tested with DG) and default-off standby cleanup; exact primary/standby output contracts and quoted SQL*Plus and private SSH listener checks.
- Mocked topology, placement, guardrail, CMK, cleanup and PDB service fixtures; exclude test fixtures from deployable-example discovery.
- Payload contract, indexes and [v2.4.0 release notes](docs/release-v2.4.0.md). Existing single-primary behavior is unchanged.

The [Frankfurt deployment](examples/oci/database/basedb/data_guard/same_region/basic/README.md) verified private SQL access to both databases, redo apply and complete cleanup on 2026-12-17. All 20 mocked plan tests passed.

## v2.3.1 — 2026-12-07

- Upgrade the existing BaseDB private-access pattern to `terraform-oci-fk-basedb` v0.2.1 and refresh current compatibility metadata.
- Add `basedb_private_access.pdb_connection_strings` and `pdb_service` using the final slash-delimited service segment, with null for missing metadata. Existing outputs remain unchanged.
- Document quoted SQL*Plus Easy Connect syntax with an interactive password prompt and add a plan-only test preserving existing output keys alongside the new PDB fields.
- Additive; one read-only data source; not exercised live. No managed-resource/address, input, CMK or topology changes. See [release notes](docs/release-v2.3.1.md).

## v2.3.0 — 2026-11-27

### Added

- Optional `data.basedb.encryption` payload with `vault_id`, `kms_key_id` and `kms_key_version_id`, using an existing Vault/AES-256 key only. Require the Vault/key pair and document prerequisite external DB-node IAM; the pattern creates no IAM, Vault or key and reads no secrets.
- Plan-only CMK coverage alongside the existing non-CMK BaseDB tests.

### Changed

- Upgrade the single-PRIMARY BaseDB pattern from `terraform-oci-fk-basedb` v0.1.0 to v0.2.0; preserve provider aliases and private topology.
- Correct BaseDB payload `compatibility.orchestrator` drift from v2.2.0 to v2.3.0 and update the module pin to v0.2.0.

### Upgrade notes

- Run `tofu init -upgrade`, then review `tofu plan` before apply. With encryption omitted, no new PRIMARY resources are expected; a live in-place upgrade was not executed for this change.
- Adding encryption to an existing DB system forces replacement. Do not add CMK in place; all three encryption fields are creation-time settings, not a rotation workflow.
- See [v2.3.0 release notes](docs/release-v2.3.0.md).

## v2.2.1 — 2026-11-21

### Documentation

- Align the OCI database, BaseDB and private-access README indexes with the ADB conventions; highlight BaseDB in the OCI examples index.
- Align the BaseDB basic example README with the ADB layout, including navigation, validation sections, license and FoggyKitchen footer.
- Remove the apostrophe from the Bastion endpoint comment as a temporary MCP indexer workaround. No infrastructure configuration, module pins or plan behavior changes.
- This patch collects the documentation updates made after v2.2.0 for the next tagged MCP indexing run; MCP freshness must be verified after reindexing.

## v2.2.0 — 2026-11-21

### Added

- OCI BaseDB private-access pattern and basic example: private VM DB system, private validation host, Bastion Service, NSGs, NAT/SGW, plan-only tests and payload documentation. Live validated in Frankfurt: Managed SSH and TCP/1521 passed; all 26 resources were destroyed after validation.

### Validation and known limitations

- Includes the architecture diagram, 11 OCI console screenshots and documented TCP validation.
- Fixed Bastion wait and first-boot package installation required retries during live validation; these limitations are documented. SQL authentication and manual port forwarding were not tested.
- See [v2.2.0 release notes](docs/release-v2.2.0.md) and [validation report](docs/pr-basedb-private-access.md).

## v2.1.0 — 2026-11-13

Minor release; landing-zone payload keys are unchanged.

| Module | Previous references | Release pin |
| --- | --- | --- |
| `terraform-az-fk-acr` | `v0.2.0` | `v0.2.2` |
| `terraform-az-fk-bastion` | `main`, `v1.0.0` | `v1.0.1` |
| `terraform-az-fk-compute` | `v0.3.5` | `v0.4.1` |
| `terraform-az-fk-firewall` | `v0.2.0` | `v0.2.1` |
| `terraform-az-fk-loadbalancer` | `v1.2.0` | `v1.2.1` |
| `terraform-az-fk-natgw` | `main`, `v1.1.0` | `v1.1.1` |
| `terraform-az-fk-nsg` | `main`, `v1.0.0` | `v1.0.1` |
| `terraform-az-fk-private-dns` | `main`, `v1.0.0` | `v1.0.1` |
| `terraform-az-fk-private-endpoint` | `main`, `v1.0.0` | `v1.0.1` |
| `terraform-az-fk-public-ip` | `main`, `v1.0.0` | `v1.0.1` |
| `terraform-az-fk-rbac` | `v0.1.2` | `v0.1.4` |
| `terraform-az-fk-routing` | `main`, `v0.4.2` | `v0.4.3` |
| `terraform-az-fk-storage` | `main` | `v1.1.0` |
| `terraform-az-fk-vnet` | `main` | `v0.1.2` |
| `terraform-az-fk-vnet-peering` | `main` | `v0.1.1` |

- Retain OCI Function v2.0.1 from main; other OCI module pins stay unchanged.
- Require OpenTofu >= 1.11.0 for Azure and bound AzureRM below v5, preserving higher minimum versions.
- Extend module-reference CI to Azure, add scheduled/manual latest-tag checks and validate all example roots with OpenTofu 1.11.6.
- Validation: 25 init, 25 validate and 12 tested roots passed; reference checks returned 0 errors. No apply/destroy. See [release notes](docs/release-v2.1.0.md) and [validation](docs/validation-v2.1.0.md).
- Replace 21 floating Azure pins with tags and add three plan-only mocked Azure tests.

## v2.0.0 — 2026-11-13

- **BREAKING:** OCI patterns and examples require `oracle/oci >= 9.12.1, < 10.0.0` and OpenTofu `>= 1.11.0`; OCI 6 is no longer supported.
- Pin all 19 composed OCI modules to compatible releases, including Compute v0.3.0, DNS Steering v0.2.0, ADB v2.0.0 and Functions v2.0.0. Replace floating OCI module references with release tags.
- Preserve ADB and Functions inputs and sensitive wallet outputs; expose only the ADB private endpoint IP in the diagnostic command.
- Add plan-only mocked tests for all nine OCI examples, module-reference CI, and payload compatibility metadata.
- Migration: run `tofu init -upgrade` in each OCI root and review `tofu plan` before applying.

See [migration details and validation results](docs/oci-provider-9-migration.md). BaseDB work is excluded from this release change.
