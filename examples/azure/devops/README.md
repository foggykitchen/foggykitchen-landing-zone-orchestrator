# Azure DevOps Examples

Azure DevOps examples compose GitHub source, an ARM OIDC service connection, pipeline configuration and Azure workload infrastructure from FoggyKitchen modules.

---

## 📂 Available Patterns

- [Build and deploy Container Apps](build_and_deploy_container_apps/README.md) with Microsoft-hosted agents, digest deployment and public ACR Basic.
- [Build and deploy AKS](build_and_deploy_aks/README.md): build and smoke-test the demo image on the private jump VM, push through the ACR Private Endpoint, and deploy from a Microsoft-hosted agent through AKS Run Command.

---

## 🧭 Start Here

Use the [AKS basic example](build_and_deploy_aks/basic/README.md) for prerequisites, agent registration, payload, commands, live RBAC results, screenshots and teardown evidence. The [Container Apps basic example](build_and_deploy_container_apps/basic/README.md) covers the Azure Blob state bootstrap, hosted agents, runs #10 and #11, digest and HTTPS verification, the Consumption profile fix and teardown.

---

## 🪪 License

Licensed under the **Universal Permissive License (UPL), Version 1.0**. See [LICENSE](../../../LICENSE) for details.

---

© 2026 [FoggyKitchen.com](https://foggykitchen.com) - Cloud. Code. Clarity.
