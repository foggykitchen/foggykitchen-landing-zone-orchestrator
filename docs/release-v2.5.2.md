# v2.5.2 — Azure Functions patterns on terraform-az-fk-function v0.2.2

The bulk ingestion and event-driven data pipeline patterns now pin function v0.2.2, restoring the latest module reference check. Both use the default OpenTofu-managed ZIP deployment. Neither passes a Log Analytics workspace ID to the Function App module, so the default diagnostics setting creates no additional resource.

**Upgrade from v2.5.1.** The module moves the existing Linux Function App address to instance `[0]`. The only change to its default resource body is the instance count. Review the plan before applying to an existing deployment.

**STATIC verification only.** Both examples passed formatting, backend-disabled initialization and validation. The upgrade was verified by comparing tagged source and the moved block. A live upgrade was not exercised. The runtime evidence in the example READMEs was recorded on 2026-10-01 with function v0.1.0.

[Bulk ingestion example](https://github.com/foggykitchen/foggykitchen-landing-zone-orchestrator/tree/v2.5.2/examples/azure/functions/bulk_ingestion_pipeline/basic) · [Event-driven example](https://github.com/foggykitchen/foggykitchen-landing-zone-orchestrator/tree/v2.5.2/examples/azure/functions/event_driven_data_pipeline/basic)
