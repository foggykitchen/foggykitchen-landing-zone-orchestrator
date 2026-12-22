# Documentation

This directory contains the **supporting architecture documentation** for FoggyKitchen Landing Zone Orchestrator.

---

## 🎯 Purpose

The documents in this directory explain:

- the architecture model used by the orchestrator
- the main engineering decisions behind the repository
- how FoggyKitchen modules are mapped into shared patterns
- how the YAML payload contract is structured

They cover:

- landing zone networking compositions for Azure and OCI
- Azure AKS teaser-tier compositions
- Azure DevOps CI/CD to private AKS and to Container Apps with public ACR
- Azure private database compositions for PostgreSQL, MySQL, SQL Database, and Cosmos DB
- Azure Functions event-driven and bulk ingestion compositions
- Azure multiregion compute failover compositions with Front Door and regional Load Balancers
- OCI private ADB access compositions
- OCI BaseDB private access and [same-region Data Guard](../examples/oci/database/basedb/data_guard/same_region/basic/README.md)
- OCI multiregion compute failover compositions
- OCI DevOps delivery compositions such as `build_only` and `build_and_deploy_oke`
- OCI Functions-based API and data patterns such as `authenticated_serverless_api`, `event_driven_data_pipeline`, and `bulk_ingestion_pipeline`

---

## 📚 Documents

- [Architecture](architecture.md)
- [Design Decisions](design-decisions.md)
- [Module Map](module-map.md)
- [Payload Contract](payload-contract.md)

---

## Azure Database Coverage

The public orchestrator currently includes Azure private database landing-zone patterns for:

| Engine | Pattern | Current private-access modes |
| --- | --- | --- |
| PostgreSQL Flexible Server | `patterns/azure/postgresql_private_access` | delegated subnet, Private Endpoint |
| Azure Database for MySQL Flexible Server | `patterns/azure/mysql_private_access` | delegated subnet, Private Endpoint |
| Azure SQL Database | `patterns/azure/sql_private_access` | Private Endpoint |
| Cosmos DB SQL API | `patterns/azure/cosmosdb_private_access` | Private Endpoint |

These patterns use self-contained single-region VNets with Azure Bastion and a private validation host. They do not reuse the broader `hub_spoke` topology.

## Azure AKS Coverage

The public orchestrator currently includes Azure AKS teaser-tier patterns:

| Scenario | Pattern | Current scope |
| --- | --- | --- |
| Private AKS basic | `patterns/azure/aks_basic` | single-region private AKS cluster with Azure Bastion, NAT Gateway egress, subnet NSGs, empty route table for `userDefinedRouting`, and a private jump host |
| Private AKS plus private ACR | `patterns/azure/aks_private_acr` | `aks_basic` shape plus ACR Premium, ACR Private Endpoint subresource `registry`, Private DNS Zone `privatelink.azurecr.io`, and `AcrPull` attachment |
| Build and deploy private AKS | `patterns/azure/devops_build_and_deploy_aks` | flat private AKS/ACR composition plus a self-hosted Build agent on the jump VM, DevOps OIDC and Microsoft-hosted Deploy through ARM Run Command |

The AKS patterns are intentionally narrower than the premium `aks_firewall_transit` blueprint. Azure Firewall transit, customer-managed keys, additional node pools, autoscaling, diagnostics, multi-region, and DR are outside these public patterns.

The public examples tree includes [examples/azure/aks/firewall_transit_basic](../examples/azure/aks/firewall_transit_basic/README.md) as a placeholder for the premium AKS firewall-transit blueprint. The implementation is distributed through the private `foggykitchen-landing-zone-blueprint` repository and requires a [FoggyKitchen Professional+ subscription](https://foggykitchen.com/membership).

## Azure DevOps Coverage

The [Container Apps example](../examples/azure/devops/build_and_deploy_container_apps/basic/README.md) uses hosted agents for both stages, WIF for registry push and deployment, and a user-assigned identity for registry pull. Its verification record covers the separate backend, runs #10 and #11, matching image digests, the verified Consumption profile fix and teardown.

The [DevOps example hierarchy](../examples/azure/devops/README.md) starts with [build-and-deploy AKS basic](../examples/azure/devops/build_and_deploy_aks/basic/README.md). Its README is the single record for setup, screenshots, successful end-to-end runs, live RBAC trials, HTTP verification and teardown. Pipeline YAML lives in the companion `foggykitchen/foggykitchen-hello-world` repository. The contract covers infrastructure and pipeline configuration; kubectl deployment belongs to YAML.

## Azure Functions Coverage

The public orchestrator currently includes Azure Functions event-driven and bulk ingestion patterns:

| Scenario | Pattern | Current scope |
| --- | --- | --- |
| Event-driven data pipeline | `patterns/azure/event_driven_data_pipeline` | API Management to `fninitiator`, Event Hub buffer, native Event Hub-triggered `fncollector`, validation-only API Management `fnvalidator`, and PostgreSQL Flexible Server delegated-subnet persistence |
| Bulk ingestion pipeline | `patterns/azure/bulk_ingestion_pipeline` | Blob Storage uploads through Event Grid to `fnbulkload`, Event Hub buffer, native Event Hub-triggered `fncollector`, validation-only API Management `fnvalidator`, and PostgreSQL Flexible Server delegated-subnet persistence |

The patterns intentionally avoid Service Connector Hub-style resources. Azure Event Hub consumption is handled through native Azure Functions trigger bindings, and API Management policy XML is generated by the API Management module where APIM is used.

## Azure Multiregion Coverage

The public orchestrator currently includes one Azure multiregion stateless failover pattern:

| Scenario | Pattern | Current scope |
| --- | --- | --- |
| Compute failover | `patterns/azure/multiregion_compute_failover` | two independent regional VNets, regional public Load Balancers, VM Scale Sets, NAT Gateway egress, and Azure Front Door Standard priority-based failover |

The pattern mirrors the OCI `multiregion_compute_failover` basic scope: stateless web failover only, no file replication, no database replication, and smaller standby capacity by default. It intentionally avoids cross-region VNet peering or VPN Gateway because the Azure failover path is Front Door to public regional origins. The runnable example includes deployment evidence for the primary response, standby failover response, Front Door origins and route, regional Load Balancers, VM Scale Sets, VNets, and NAT Gateways.

---

## 🧭 Recommended Reading Order

1. [Architecture](architecture.md)
2. [Payload Contract](payload-contract.md)
3. [Module Map](module-map.md)
4. [Design Decisions](design-decisions.md)

---

## 🪪 License

Licensed under the **Universal Permissive License (UPL), Version 1.0**.  
See [LICENSE](../LICENSE) for details.

---

© 2026 [FoggyKitchen.com](https://foggykitchen.com) - Cloud. Code. Clarity.
