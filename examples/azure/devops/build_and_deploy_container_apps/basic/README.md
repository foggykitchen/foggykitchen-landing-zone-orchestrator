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

Run both steps from this directory. First create the state backend using the signed-in Azure CLI identity. The bootstrap has its own local state. Keep a protected backup of `bootstrap/terraform.tfstate` for backend maintenance.

```bash
umask 077
export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"
tofu -chdir=bootstrap init
tofu -chdir=bootstrap apply
```

The bootstrap creates a dedicated resource group, a versioned storage account and a private blob container. It grants the current identity Storage Blob Data Contributor on the container. Allow time for this role assignment to propagate if backend initialization reports an authorization error.

Then initialize the workload with the storage account name and prepare the plan. Destroying the workload leaves its backend available.

```bash
tofu init -backend-config="storage_account_name=$(tofu -chdir=bootstrap output -raw storage_account_name)"
tofu validate
tofu plan -out=reviewed.tfplan
```

For an existing deployment with a populated local state, back it up securely first. Use `tofu init -migrate-state` with the same `-backend-config` argument, then confirm that `tofu state list` contains the existing resources before planning. An existing remote backend needs its original configuration or an explicit state migration.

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

**STATIC — 2026-12-22, OpenTofu 1.11.6.** All six mocked plans passed, including four invalid payload-input cases. The additional resource checks passed for topology, federation trust, registry and app permissions, pipeline authorization and pipeline-owned image. The first mocked run exposed a missing GitHub token input. The suite now supplies an inert test value directly to the module.

**DEPLOYED — 2026-12-22.** The state bootstrap created four resources. The first workload apply stopped at pipeline creation because the GitHub token could not configure the repository webhook. After granting webhook access, a fresh plan resumed the same deployment and completed the pipeline and its three authorizations.

**RUNTIME — 2026-12-22.** Pipeline run #10 completed in 1 minute 45 seconds. It built commit `9ef1c31` and deployed revision `fk-devops-aca-app--0000001`. Its image digest matched both the `IMAGE_METADATA` artifact and ACR tag `10` (`sha256:9f7038f0f304a0467b3eef676795865591431e6eac0b1ede4302796a90a227c4`). An independent HTTPS request returned 200 and the response matched the commit’s `src/index.html` byte for byte.

The post-deployment `tofu plan -detailed-exitcode` returned 2 (0 to add, 2 to change, 0 to destroy). It proposed clearing the app’s `workload_profile_name` and removing the environment’s `Consumption` workload profile. The deployed image was absent from the proposed changes. Figures 2–7 document run #10.

<img src="diagrams/azure_devops_build_and_deploy_container_apps_basic_resource_group.jpg" alt="The workload resource group contains the Container App, its environment, Log Analytics workspace, pull identity and container registry." width="900"/>

**Figure 2.** The workload resource group contains the Container App, its environment, Log Analytics workspace, pull identity and container registry.

<img src="diagrams/azure_devops_build_and_deploy_container_apps_basic_acr_repository.jpg" alt="ACR lists tag 10 for foggykitchen-hello-world and the manifest digest published by Build." width="900"/>

**Figure 3.** ACR lists tag 10 for foggykitchen-hello-world and the manifest digest published by Build.

<img src="diagrams/azure_devops_build_and_deploy_container_apps_basic_pipeline_run.jpg" alt="Run #10 on master completed both stages and published one artifact. Azure DevOps also recorded a warning when posting the commit status to GitHub." width="900"/>

**Figure 4.** Run #10 on master completed both stages and published one artifact. Azure DevOps also recorded a warning when posting the commit status to GitHub.

<img src="diagrams/azure_devops_build_and_deploy_container_apps_basic_deploy_logs.jpg" alt="The Deploy log records a timed-out HTTPS probe followed by successful verification of the page and deployed image digest." width="900"/>

**Figure 5.** The Deploy log records a timed-out HTTPS probe followed by successful verification of the page and deployed image digest.

<img src="diagrams/azure_devops_build_and_deploy_container_apps_basic_active_revision.jpg" alt="Azure Portal shows the active Container App revision running after deployment." width="900"/>

**Figure 6.** Azure Portal shows the active Container App revision running after deployment.

<img src="diagrams/azure_devops_build_and_deploy_container_apps_basic_application.jpg" alt="The public HTTPS endpoint serves the FoggyKitchen page packaged in the tested image." width="900"/>

**Figure 7.** The public HTTPS endpoint serves the FoggyKitchen page packaged in the tested image.

[Upstream example 02 at v0.2.0](https://github.com/foggykitchen/terraform-az-fk-devops-pipeline/tree/v0.2.0/examples/02_container_build_and_deploy) records module run #5, matching digests, successful HTTPS verification and a subsequent plan with exit 0. Its first apply encountered a named workload profile rejected by Consumption and a missing GitHub token. Run #10 also left the profile unset. Both examples used Container Apps v0.3.0. The evidence from run #5 does not establish why Azure returned different profile settings in run #10.

---

## Consumption profile live retest — 2026-12-22

The environment declared one workload profile with name and type `Consumption`, and the app selected that profile. OpenTofu 1.11.6 and AzureRM 4.81.0 verified this configuration on a fresh deployment.

| Check | Result |
| --- | --- |
| Plan after provisioning, before Build | `tofu plan -detailed-exitcode` returned **0** |
| Pipeline #5, run #11 on master | Build and Deploy succeeded in 1m 57s, commit `9ef1c31` |
| Image identity | ACR tag `11`, artifact `IMAGE_METADATA` and active revision `fk-devops-aca-app--0000001` all used `sha256:456a92310b5804ef7d19d409a9b9ffc71b0da8877cdbb85ac784369fbed18c9f` |
| HTTPS | HTTP 200, response matched the commit’s `src/index.html` byte for byte |
| Plan after Deploy | `tofu plan -detailed-exitcode` returned **0** |

Cleanup removed all 21 workload resources and all four backend resources. The environment took 20m 7s to delete. Both state lists were empty after their respective destroys. Verification confirmed the absence of both resource groups, the backend storage account and the active DevOps project.

During provisioning, Azure returned HTTP 409 (`ManagedEnvironmentOperationInProgress`) and later completed the requested environment asynchronously. After confirming its creation time, tags, profile and successful status, a full plan imported that environment and created the seven remaining resources. This retest verifies a fresh deployment. For an existing environment, inspect the upgrade plan for replacement before applying.

---

## 💰 Cost

Basic ACR incurs a standing charge. Consumption scales from zero to one replica. Requests, active compute and Log Analytics ingestion can incur charges. The workspace uses 30-day retention and a 0.1 GB daily quota. Hosted agent availability and billing depend on the organization's parallel jobs.

---

## 🧹 Cleanup

### 1. Destroy the workload

Save the evidence you need from Azure DevOps and ACR first. From the basic example directory, run `tofu destroy` and review the plan. Then run `tofu state list` while the remote backend is still available.

On 2026-12-22, OpenTofu destroyed all 21 workload resources in one run. The state listed no resources, `az group exists --name rg-fk-devops-container-apps` returned `false`, and the Azure DevOps projects API returned HTTP 404 for the project ID. The Container Apps environment spent **22 minutes and 3 seconds** deleting. Azure reported `ScheduledForDelete` during that wait.

### 2. Retire the dedicated state backend

The bootstrap uses local state and has a separate lifecycle. At the end of step 1, the account `<backend-storage-account>` still held the empty workload state at `tfstate/container-apps/basic.tfstate`. Deleting the account also removes access to previous state versions.

Before retiring the backend, verify that the workload state is empty and that the group, account and container hold only this example’s resources and state versions. From `bootstrap/`, temporarily override the storage account’s `prevent_destroy` guard for the approved teardown:

```bash
umask 077
cat > decommission_override.tf <<'EOF'
resource "azurerm_storage_account" "state" {
  lifecycle {
    prevent_destroy = false
  }
}
EOF
tofu plan -destroy -out=decommission.tfplan
```

Review the plan for exactly four deletions: the container-scoped role assignment, the blob container, the storage account and its resource group. Apply the reviewed plan, remove the temporary files and verify the result:

```bash
tofu apply decommission.tfplan
rm -f decommission_override.tf decommission.tfplan
tofu state list
az group exists --name rg-fk-devops-container-apps-state
```

On 2026-12-22, the backend destroy completed with **4 destroyed**. The local bootstrap state listed no resources, Azure returned `false` for the backend resource group, and the subscription contained zero storage accounts named `<backend-storage-account>`. The temporary override and teardown plan were removed. Both cleanup stages are complete.


---

[Available variants](../README.md) · [Azure DevOps examples](../../README.md) · [Reusable pattern](../../../../../patterns/azure/devops_build_and_deploy_container_apps/README.md)

---

## 🪪 License

Licensed under the **Universal Permissive License (UPL), Version 1.0**. See [LICENSE](../../../../../LICENSE) for details.

---

© 2026 [FoggyKitchen.com](https://foggykitchen.com) - Cloud. Code. Clarity.
