# Shared infrastructure plan fixture

The four symlinks load the production pattern up to the pipeline registration boundary. OpenTofu mocks generate arbitrary strings for computed endpoint IDs, while the pipeline requires a UUID. This fixture plans the actual WIF connection, group, permissions inputs and runtime resources. A second plan exercises the full example with typed DevOps outputs and verifies the pipeline grants.

[Mocked plan tests](../../hosted.tftest.hcl) · [Basic example](../../../README.md)

---

## 🪪 License

Licensed under the **Universal Permissive License (UPL), Version 1.0**. See [LICENSE](../../../../../../../../LICENSE) for details.

---

© 2026 [FoggyKitchen.com](https://foggykitchen.com) - Cloud. Code. Clarity.
