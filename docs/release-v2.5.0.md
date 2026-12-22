# v2.5.0 — Azure DevOps build and deploy to Container Apps

The second Azure DevOps pattern provisions a private project, individual pipeline authorizations, public ACR Basic and a Consumption app with 0–1 replicas. Build and Deploy run on Microsoft-hosted agents using the ARM WIF connection. The app pulls with its own managed identity. The caller-owned YAML deploys the digest recorded by Build.

**STATIC only, 2026-12-22.** OpenTofu 1.11.6 passed formatting, backend-disabled initialization, validation and six mocked plans. The plan checks cover the resource inventory, RBAC scopes, federation trust, pipeline permissions and pipeline-managed image. Both pin checks passed for 51 modules. The tagged release was verified statically. Subsequent run #10 and teardown are documented in the [current example](../examples/azure/devops/build_and_deploy_container_apps/basic/README.md). Upstream run #5 is evidence for the module example. The GitHub source PAT is retained in state and requires an encrypted, access-controlled backend.

[Example, architecture diagram and operator procedure](../examples/azure/devops/build_and_deploy_container_apps/basic/README.md) · [Pattern and seven module pins](../patterns/azure/devops_build_and_deploy_container_apps/README.md)
