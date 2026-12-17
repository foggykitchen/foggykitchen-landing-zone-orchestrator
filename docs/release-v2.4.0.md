# Orchestrator v2.4.0 — release notes

The Frankfurt deployment on 2026-12-17 verified Managed SSH, SQL access to both private databases, redo apply and full teardown.

## Added

- `patterns/oci/basedb_data_guard_same_region` and `examples/oci/database/basedb/data_guard/same_region/basic`: existing compartment, one VCN/region, two private subnets, NAT/SGW, private OL9 client and client-only OCI Bastion Managed SSH.
- BaseDB v0.2.1 PRIMARY + physical STANDBY, EE, MAXIMUM_PERFORMANCE/ASYNC, ADG off, distinct AD/FD placement, six reference DB NSG rules, private SSH/SQL*Net, HTTPS via NAT/SGW and ICMP PMTUD.
- Optional existing PRIMARY CMK with pair/version guardrails and external IAM prerequisite. Same-region key inheritance; no Vault/key/IAM creation or secret reads. CMK+DG and Vault reachability in this private composition remain UNVERIFIED and disabled by default.
- Default-off standby cleanup with blueprint-compatible payload; exact primary/standby output contracts and normalized primary PDB service. No standby PDB service or switchover automation.
- Plan-only mocked topology/security/placement/CMK/cleanup/output tests, production-output fixture for PDB parsing, and planned-resource assertions. Test fixture roots are excluded from deployable-example discovery.

## Validation and acceptance boundary

OpenTofu 1.11.6 passed all 20 mocked plan tests. Additional checks passed for all five inspected plans.

The [live validation record](../examples/oci/database/basedb/data_guard/same_region/basic/README.md#live-verification-in-frankfurt-on-2026-12-17) documents a READ WRITE primary, a MOUNTED physical standby and redo sequence 8 being received and applied. Both systems terminated during one 42m02s destroy with the cleanup hook disabled. A post-deployment no-change plan and CMK with Data Guard remain unverified.

## Compatibility and cost

This is an additive pattern and payload; it does not migrate or replace the existing single-primary pattern. Two paid EE BaseDB systems, a small client VM and NAT incur costs. Review regional version availability, quotas and IAM before any approved deployment. Adding CMK to an existing DB system forces replacement; never treat it as an in-place toggle.

Released module pins: BaseDB v0.2.1, VCN v0.3.0, NSG v0.2.0, Compute v0.3.0, Bastion Service v0.2.0. OpenTofu >= 1.11.0, OCI >= 9.12.1 and < 10.0.0. See the [example](../examples/oci/database/basedb/data_guard/same_region/basic/README.md) for the full procedure and limitations.
