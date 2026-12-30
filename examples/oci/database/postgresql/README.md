# OCI Database with PostgreSQL Examples

Both examples use the [PostgreSQL private access pattern](../../../../patterns/oci/postgresql_private_access/README.md) in one existing compartment. Choose the node count when you create the DB system.

---

## 🎯 Purpose

Use the single-node example to test private SQL access through OCI Bastion. Choose the HA example to check how the primary and reader endpoints behave during a controlled failover.

---

## 📂 Available PostgreSQL Domains

| Domain | Basic example | Verification |
| --- | --- | --- |
| [Private access](private_access/README.md) | [One writer](private_access/basic/README.md) | Mocked plans |
| [High availability](high_availability/README.md) | [One writer and two readers](high_availability/same_region/basic/README.md) | Mocked plans and a live plan in Frankfurt |

[OCI database examples](../README.md) · [Release notes](../../../../docs/release-v2.6.0.md)

---

## 🪪 License

Licensed under the **Universal Permissive License (UPL), Version 1.0**.
See [LICENSE](../../../../LICENSE) for details.

---

© 2026 [FoggyKitchen.com](https://foggykitchen.com) - Cloud. Code. Clarity.
