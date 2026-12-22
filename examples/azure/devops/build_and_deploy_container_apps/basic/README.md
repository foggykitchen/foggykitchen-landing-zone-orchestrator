# Azure DevOps Build and Deploy to Container Apps — Basic

This example creates a private Azure DevOps project and a dedicated Azure resource group. Both pipeline stages run on Microsoft-hosted Ubuntu agents. Build pushes to a public-endpoint Basic registry and publishes the immutable image reference. Deploy updates a single Container App and checks its HTTPS response.

## 🏗️ Architecture

<img src="diagrams/azure_devops_build_and_deploy_container_apps_basic_architecture.jpg" alt="Hosted build pushes to ACR. Deploy reads the digest artifact and updates the Container App, which pulls using its managed identity." width="900"/>

**Figure 1.** Build and Deploy share the pipeline service principal. The running app has a separate pull identity.

---

## 📋 Prerequisites

- OpenTofu 1.11 or later, Azure CLI, an Azure subscription and an existing Azure DevOps organization with Microsoft-hosted parallelism. The bootstrap identity needs access to create the resource group, assign roles at the resource scopes, create Entra applications, service principals and federated credentials, and administer projects and service connections.
- Configure AzureRM/AzureAD authentication for the bootstrap identity and the Azure DevOps provider independently. Keep the GitHub source PAT available to both plan and apply via `AZDO_GITHUB_SERVICE_CONNECTION_PAT`. Use a short-lived source credential limited to the caller repository. The GitHub connection in DevOps v0.2.0 supports PAT authentication only and stores the PAT in state. Configure an encrypted, access-controlled remote backend before provisioning. Protect saved plans the same way.
- Use the public ACR endpoint with Microsoft-hosted agents. A private registry or private environment requires a self-hosted agent with private routing and DNS. The [AKS DevOps blueprint](../../build_and_deploy_aks/basic/README.md) demonstrates that topology.

---

## ⚙️ Configure and Provision

Copy `terraform.tfvars.example` to an ignored `terraform.tfvars` and replace the subscription, tenant and organization placeholders. Review [landing-zone.yaml](landing-zone.yaml) for names, tags and location. The registry name combines the payload prefix with a deterministic resource group hash to meet global uniqueness. Organization URL, tenant and subscription are rendered from the same inputs used by the providers. Supply credentials externally.

After configuring the backend, prepare the plan from this directory.

```bash
tofu init
tofu validate
tofu plan -out=reviewed.tfplan
```

With explicit deployment approval, use `tofu apply reviewed.tfplan`. The definition skips its first run.

---

## ▶️ Run and Verify

The application repository owns [azure-pipelines-cicd.yml on master](https://github.com/foggykitchen/foggykitchen-hello-world/blob/master/azure-pipelines-cicd.yml). Both stages use AzureCLI@2 and the ARM workload identity federation (WIF) connection `fk-azure-oidc`. Keep that connection name and the variable group name `fk-configuration` aligned with the caller YAML.

| Identity | Scope and responsibility |
| --- | --- |
| Bootstrap | Provisions Azure and Azure DevOps resources and creates the Entra federation trust. |
| Pipeline service principal | AcrPush on ACR, Contributor on the Container App and Reader on the resource group. The pipeline has individual authorization for the ARM connection, GitHub connection and variable group. |
| App user-assigned managed identity | AcrPull on the same registry. Used only by the running app. |

The restricted variable group contains six non-secret values: `environment`, `acrName`, `acrLoginServer`, `resourceGroupName`, `containerAppName` and `applicationUrl`. The ARM connection supplies the federation issuer and subject. There is no Key Vault-linked group.

With separate approval to run the pipeline, queue it once on `master`. Compare the digest in ACR with the image in the `IMAGE_METADATA` artifact and the active revision. Verify the HTTPS response against the expected application content. Finally run `tofu plan -detailed-exitcode` and require exit 0. Container Apps v0.3.0 selects its pipeline-managed resource and ignores only the first container's image on that app. OpenTofu continues to own scaling, ingress, registry and identity settings.

---

## ✅ Verification

From the repository root, reproduce the static checks with:

```bash
python3 scripts/validate-examples.py --example examples/azure/devops/build_and_deploy_container_apps/basic
```

**STATIC only — 2026-12-22, OpenTofu 1.11.6.** All six mocked plans passed, including four invalid payload-input cases. The additional resource checks passed for topology, federation trust, registry and app permissions, pipeline authorization and pipeline-owned image. The first mocked run exposed a missing GitHub token input. The suite now supplies an inert test value directly to the module. DEPLOYED and RUNTIME evidence, run ID and deployment timings are unavailable because live execution was not approved for this composition.

[Upstream example 02 at v0.2.0](https://github.com/foggykitchen/terraform-az-fk-devops-pipeline/tree/v0.2.0/examples/02_container_build_and_deploy) records module run #5, matching digests, successful HTTPS verification and a subsequent plan with exit 0. Its first apply encountered a named workload profile rejected by Consumption and a missing GitHub token. This composition leaves the workload profile unset.

---

## 💰 Cost

Basic ACR incurs a standing charge. Consumption scales from zero to one replica. Requests, active compute and Log Analytics ingestion can incur charges. The workspace uses 30-day retention and a 0.1 GB daily quota. Hosted agent availability and billing depend on the organization's parallel jobs.

---

## 🧹 Cleanup

Review the project, pipeline history and registry contents before deletion. With approval, run `tofu destroy`. Upstream example 02 needed a retry while federated credential deletion propagated. If that specific error recurs, verify the credential was removed, allow propagation and retry the full destroy once. Verify empty state with `tofu state list`, absence of the resource group in Azure and absence of the project in Azure DevOps.

---

[Available variants](../README.md) · [Azure DevOps examples](../../README.md) · [Reusable pattern](../../../../../patterns/azure/devops_build_and_deploy_container_apps/README.md)

---

## 🪪 License

Licensed under the **Universal Permissive License (UPL), Version 1.0**. See [LICENSE](../../../../../LICENSE) for details.

---

© 2026 [FoggyKitchen.com](https://foggykitchen.com) - Cloud. Code. Clarity.
