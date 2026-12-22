# v2.5.1 — Fix Container Apps workload profile drift

The Azure DevOps Container Apps pattern declares one environment workload profile named `Consumption` and selects it on the app. It continues to use Container Apps module v0.3.0 and the same seven pinned modules. This release also includes the dedicated Azure Blob state bootstrap and its cleanup procedure.

On 2026-12-22, a fresh deployment with OpenTofu 1.11.6 and AzureRM 4.81.0 returned plan exit 0 before and after pipeline run #11. The build artifact, ACR tag and active revision had the same image digest. The public endpoint returned HTTP 200 and served the expected page byte for byte. Cleanup removed 21 workload resources and four backend resources.

For an existing deployment, review the plan before applying. AzureRM can require environment replacement when adding the first profile to an environment whose refreshed profile set is empty. Follow the state migration procedure if adopting the example backend.

[Example, migration procedure and live verification](https://github.com/foggykitchen/foggykitchen-landing-zone-orchestrator/blob/v2.5.1/examples/azure/devops/build_and_deploy_container_apps/basic/README.md)
