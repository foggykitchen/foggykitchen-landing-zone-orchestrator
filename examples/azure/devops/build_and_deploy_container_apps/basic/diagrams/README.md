# Azure Container Apps CI/CD Architecture and Deployment

| File | Description |
| --- | --- |
| [Architecture JPG](azure_devops_build_and_deploy_container_apps_basic_architecture.jpg) | **Figure 1.** Build pushes to ACR. Deploy reads the recorded digest and updates the Container App. The app pulls with its own identity. |
| [Resource group JPG](azure_devops_build_and_deploy_container_apps_basic_resource_group.jpg) | **Figure 2.** The workload resource group contains the Container App, its environment, Log Analytics workspace, pull identity and container registry. |
| [ACR repository JPG](azure_devops_build_and_deploy_container_apps_basic_acr_repository.jpg) | **Figure 3.** ACR lists tag 10 for foggykitchen-hello-world and the manifest digest published by Build. |
| [Pipeline run JPG](azure_devops_build_and_deploy_container_apps_basic_pipeline_run.jpg) | **Figure 4.** Run #10 on master completed both stages and published one artifact. Azure DevOps also recorded a warning when posting the commit status to GitHub. |
| [Deploy logs JPG](azure_devops_build_and_deploy_container_apps_basic_deploy_logs.jpg) | **Figure 5.** The Deploy log records a timed-out HTTPS probe followed by successful verification of the page and deployed image digest. |
| [Active revision JPG](azure_devops_build_and_deploy_container_apps_basic_active_revision.jpg) | **Figure 6.** Azure Portal shows the active Container App revision running after deployment. |
| [Application JPG](azure_devops_build_and_deploy_container_apps_basic_application.jpg) | **Figure 7.** The public HTTPS endpoint serves the FoggyKitchen page packaged in the tested image. |

The [basic example](../README.md) documents the architecture, mocked tests and live verification for run #10.

---

## 🪪 License

Licensed under the **Universal Permissive License (UPL), Version 1.0**. See [LICENSE](../../../../../../LICENSE) for details.

---

© 2026 [FoggyKitchen.com](https://foggykitchen.com) - Cloud. Code. Clarity.
