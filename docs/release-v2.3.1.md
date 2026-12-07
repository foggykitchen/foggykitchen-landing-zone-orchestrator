# v2.3.1 — Release notes

Upgrade the existing BaseDB private-access pattern from BaseDB v0.2.0 to v0.2.1. This clears its stale module pin and adds PDB connection metadata without changing existing output keys, inputs, managed resources, resource addresses, CMK configuration or network topology.

- `basedb_private_access.pdb_connection_strings`: map of target PDB names to provider-reported connection string lists; empty if no PDBs are returned.
- `basedb_private_access.pdb_service`: final slash-delimited segment of the first PDB default connection string, preserving bare service names; null when metadata is missing. Multiple PDBs follow OCI list order; select an explicit map entry when needed.
- Quote the SQL*Plus Easy Connect identifier in `CONNECT system@"//<host>:1521/<pdb_service>"` after `sqlplus -L /nolog`; enter the password only at the prompt. SYSTEM is a lab login, not an application-account model.

**Additive; one read-only data source; not exercised live.** The new lookup uses `oci.target` and the target database ID; the deployment identity needs PDB list/read permissions. Plan-only provider mocks do not establish OCI metadata availability, PDB readiness or SQL authentication. Historical live evidence remains unchanged.

Reinitialize modules and review `tofu plan` before any approved apply. No apply/destroy was performed for this release. Validation passed: seven plan-only example tests, four supplemental isolated service-expression checks, formatting, initialization and validation, plus module pin checks (49 modules, zero errors).
