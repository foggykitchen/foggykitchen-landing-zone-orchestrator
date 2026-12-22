# Azure DevOps Build and Deploy to Container Apps Pattern

A flat pattern creates a dedicated resource group and a private Azure DevOps project in an existing organization. Both stages use Microsoft-hosted agents. The project owns the WIF connection, GitHub source connection and restricted non-secret configuration group. The pipeline module authorizes the three resources individually. The caller repository owns the Build and Deploy YAML.

---

## 🧩 Component Modules

| FoggyKitchen module | Pin | Responsibility |
| --- | --- | --- |
| terraform-az-fk-devops | v0.2.0 | Project, Entra app/SP, ARM connection and federated trust, GitHub PAT connection, variable group |
| terraform-az-fk-devops-pipeline | v0.2.0 | YAML definition and per-pipeline permissions |
| terraform-az-fk-acr | v0.2.2 | Basic public endpoint with registry admin disabled |
| terraform-az-fk-container-apps | v0.3.0 | Consumption environment, public app, pipeline-owned image, 0–1 replicas |
| terraform-az-fk-managed-identity | v0.1.0 | Runtime user-assigned identity |
| terraform-az-fk-rbac | v0.1.4 | Registry push/pull grants, Contributor on the app and Reader on the group |
| terraform-az-fk-log-analytics | v1.0.0 | App environment logs |

---

## 📄 Payload Scope

Pass a YAML template path and non-secret organization/subscription inputs. The GitHub PAT comes from the environment and persists in state. An encrypted, access-controlled remote backend is required for deployment. Outputs expose resource and connection identifiers, registry login server and public application URL.

---

## 🔐 Identity and Image Ownership

The public registry lets the hosted Build stage push an image. Deploy uses the digest from the build artifact. The container module ignores subsequent changes to the first container's image when pipeline ownership is enabled. The environment declares a single Consumption profile and the app selects it by name. When upgrading an existing deployment, review the plan for environment replacement before applying.

---

## 📂 Examples

- [Basic Container Apps CI/CD](../../../examples/azure/devops/build_and_deploy_container_apps/basic/README.md) includes the payload, state bootstrap, architecture diagram, deployment screenshots, profile drift and teardown results.

---

## 🪪 License

Licensed under the **Universal Permissive License (UPL), Version 1.0**. See [LICENSE](../../../LICENSE) for details.

---

© 2026 [FoggyKitchen.com](https://foggykitchen.com) - Cloud. Code. Clarity.
