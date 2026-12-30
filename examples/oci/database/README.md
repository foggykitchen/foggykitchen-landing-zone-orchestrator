# OCI Database Examples

This directory contains **OCI database-focused payload examples** organized by database service and access pattern.

---

## 🎯 Purpose

The goal of this section is to group OCI database examples in a way that stays readable as more services, private access, and disaster recovery variants are added.

Current emphasis:

- [OCI Database with PostgreSQL](postgresql/README.md) with one writer or a three-node same-region system
- private BaseDB VM system access using OCI Bastion Service
- [same-region BaseDB Data Guard](basedb/data_guard/same_region/basic/README.md) for AD/FD availability
- lightweight validation host patterns for private SQL*Net reachability

New database services follow `database/<service>`. Existing Autonomous Database examples remain under `examples/oci/adb`.

---

## 📂 Available Database Services

- [BaseDB examples](basedb/README.md)
- [PostgreSQL examples](postgresql/README.md)
- [Autonomous Database examples](../adb/README.md)

---

## 🪪 License

Licensed under the **Universal Permissive License (UPL), Version 1.0**.
See [LICENSE](../../../LICENSE) for details.

---

© 2026 [FoggyKitchen.com](https://foggykitchen.com) - Cloud. Code. Clarity.
