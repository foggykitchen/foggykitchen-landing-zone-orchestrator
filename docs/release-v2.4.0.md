# Orchestrator v2.4.0 — release draft

**Live acceptance pending.** The initial Frankfurt DB launch returned HTTP 400 because OCI could not reach Object Storage from the database subnet.

## Added

- `patterns/oci/basedb_data_guard_same_region` and `examples/oci/database/basedb/data_guard/same_region/basic`: existing compartment, one VCN/region, two private subnets, NAT/SGW, private OL9 client and client-only OCI Bastion Managed SSH.
- BaseDB v0.2.1 PRIMARY + physical STANDBY, EE, MAXIMUM_PERFORMANCE/ASYNC, ADG off, distinct AD/FD placement, six reference DB NSG rules, private SSH/SQL*Net, HTTPS via NAT/SGW and ICMP PMTUD.
- Optional existing PRIMARY CMK with pair/version guardrails and external IAM prerequisite. Same-region key inheritance; no Vault/key/IAM creation or secret reads. CMK+DG and Vault reachability in this private composition remain UNVERIFIED and disabled by default.
- Default-off standby cleanup with blueprint-compatible payload; exact primary/standby output contracts and normalized primary PDB service. No standby PDB service or switchover automation.
- Plan-only mocked topology/security/placement/CMK/cleanup/output tests, production-output fixture for PDB parsing, and planned-resource assertions. Test fixture roots are excluded from deployable-example discovery.

## Validation and acceptance boundary

Pattern and example are initialized with `-backend=false` and validated; tests use mocked providers and `command = plan`. Exact results belong in the PR. Existing v2.3.1 private-access tests must remain green and its implementation is unchanged.

The earlier failed Frankfurt deployment was fully removed. The revised configuration still requires live acceptance. Historical upstream same-region cleanup is documented separately and is not new live evidence. Future acceptance must verify client DNS/SQL*Net, quoted interactive SQL*Plus, primary/standby roles and redo apply, client-to-DB TCP/22 reachability, unchanged plan and complete cleanup. The basic example uses OCI 9.12.1, database 23.26.4.0.0, Frankfurt AD-3/FD-1 and AD-1/FD-2, and keeps both subnets private behind OCI Bastion.

## Compatibility and cost

This is an additive pattern and payload; it does not migrate or replace the existing single-primary pattern. Two paid EE BaseDB systems, a small client VM and NAT incur costs. Review regional version availability, quotas and IAM before any approved deployment. Adding CMK to an existing DB system forces replacement; never treat it as an in-place toggle.

Released module pins: BaseDB v0.2.1, VCN v0.3.0, NSG v0.2.0, Compute v0.3.0, Bastion Service v0.2.0. OpenTofu >= 1.11.0, OCI >= 9.12.1 and < 10.0.0. See the [example](../examples/oci/database/basedb/data_guard/same_region/basic/README.md) for the full procedure and limitations.
