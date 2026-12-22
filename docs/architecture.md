# Architecture

This document explains the **high-level architecture model** used by FoggyKitchen Landing Zone Orchestrator.

---

## 🎯 Purpose

The goal of this repository is not to create one giant landing zone supermodule.  
Instead, it provides a **thin orchestration layer** that composes reusable FoggyKitchen modules into architecture-driven patterns.

The core idea is:

- YAML payloads describe architecture intent
- shared HCL patterns implement that intent
- examples provide payload variants and thin wrappers

---

## 🧠 Core Model

The orchestrator treats YAML as an **architecture contract** rather than a raw resource manifest.

The payload expresses:

- topology
- access model
- routing intent
- security intent
- feature switches
- workload placement
- explicit DNS link intent where applicable
- interconnect staging intent where needed in blueprint-tier scenarios

Terraform / OpenTofu then maps that intent to **statically declared** FoggyKitchen module calls and, in a few cases, explicit provider resources where the module catalog is not yet complete.

---

## 📂 Repository Architecture

The repository is organized around two layers:

1. `patterns/`
   - shared HCL orchestration logic
   - one directory per reusable architecture pattern
2. `examples/`
   - payload-driven example variants
   - thin wrappers that call shared patterns

This separation keeps the implementation:

- understandable
- testable
- scalable as more examples are added

---

## ✨ Currently Implemented Pattern Families

### Azure

- `hub_spoke`
- `private_endpoint`
- `firewall_transit`
- `aks_basic`
- `aks_private_acr`
- `devops_build_and_deploy_aks`
- `devops_build_and_deploy_container_apps`
- `bulk_ingestion_pipeline`
- `event_driven_data_pipeline`
- `multiregion_compute_failover`
- `postgresql_private_access`
- `sql_private_access`
- `mysql_private_access`
- `cosmosdb_private_access`

### OCI

- `basedb_data_guard_same_region`
- `basedb_private_access`
- `adb_private_access`
- `authenticated_serverless_api`
- `multiregion_compute_failover`
- `drg_cross_region`
- `lpg_local_peering`
- `devops_build_only`
- `devops_build_and_deploy_oke`
- `bulk_ingestion_pipeline`
- `event_driven_data_pipeline`

## Azure Database Coverage

Azure database private-access patterns share a deliberately small topology:

- one self-contained single-region VNet
- one client subnet for the validation host
- one `AzureBastionSubnet` for operator access
- either one delegated database subnet or one Private Endpoint subnet
- one subnet-associated NSG for validation-path controls
- Private DNS linked to the VNet
- public database access disabled

| Engine | Pattern | Mode | Azure access target | Validation port |
| --- | --- | --- | --- | --- |
| PostgreSQL Flexible Server | `postgresql_private_access` | delegated subnet | `Microsoft.DBforPostgreSQL/flexibleServers` subnet delegation | `5432` |
| PostgreSQL Flexible Server | `postgresql_private_access` | Private Endpoint | `postgresqlServer` with `privatelink.postgres.database.azure.com` | `5432` |
| Azure Database for MySQL Flexible Server | `mysql_private_access` | delegated subnet, Private Endpoint | `Microsoft.DBforMySQL/flexibleServers` subnet delegation or `mysqlServer` Private Endpoint with `privatelink.mysql.database.azure.com` | `3306` |
| Azure SQL Database | `sql_private_access` | Private Endpoint | `sqlServer` with `privatelink.database.windows.net` | `1433` |
| Cosmos DB SQL API | `cosmosdb_private_access` | Private Endpoint | `Sql` with `privatelink.documents.azure.com` | `443` |

These patterns intentionally do not model multi-spoke app-to-data routing, cross-region database replication, secure variants with identity/CMK/diagnostics, or governance concerns.

## 🧩 Pattern Responsibilities

### Azure Hub-and-Spoke

Focus:

- core network boundary
- hub and spokes
- peering
- optional route tables
- NSGs
- NAT
- Bastion
- optional private DNS
- optional private VM workload
- optional internal load balancer

Example variants:

- `basic` for pure network foundation
- `routing` for router-VM-based spoke-to-spoke transit

### Azure Private Endpoint

Focus:

- reuse hub-and-spoke core
- add Storage
- add private endpoints
- add private DNS zone integration
- optionally add a storage-aware consumer VM through `compute_storage_mounts`

The current routed storage example uses:

- router-VM-based transit between spokes
- Storage private endpoints hosted in the data spoke
- an app VM in another spoke that mounts Azure Files through the private endpoint path

This is intentionally modeled as a private endpoint pattern specialization rather than as a generic extension to the shared `hub_spoke` compute contract.

### Azure Firewall Transit

Focus:

- hub-and-spoke transit pattern
- centralized east-west inspection
- centralized north-south egress
- route tables pointing to Azure Firewall private IP

### Azure AKS Teaser Patterns

Focus:

- teaser-tier private AKS baselines
- one self-contained VNet with an AKS node subnet, a jump subnet, and `AzureBastionSubnet`
- AKS private cluster using Azure CNI
- empty route table associated to the AKS node subnet for AKS `userDefinedRouting`
- NAT Gateway associated to the AKS node and jump subnets for outbound egress
- subnet-associated NSGs denying direct Internet inbound
- Azure Bastion for operator SSH access to the private jump host
- lightweight private jump host for AKS private API DNS and TCP `443` checks
- optional private ACR teaser through `aks_private_acr`, using ACR Premium, Private Endpoint subresource `registry`, and Private DNS Zone `privatelink.azurecr.io`
- single-region AKS baselines without Azure Firewall, customer-managed keys, diagnostics, additional node pools, autoscaling, hub-spoke transit, or DR

### Azure DevOps Build and Deploy AKS

`devops_build_and_deploy_aks` is a separate flat pattern using the private AKS/ACR infrastructure shape. It directly composes the network, registry, cluster and operator modules rather than calling another pattern.

- GitHub supplies the demo source, Dockerfile and `azure-pipelines-cicd-aks.yml`.
- The existing private jump VM also hosts Docker and the self-hosted Azure Pipelines Build agent. The pattern creates its pool, project queue and per-pipeline authorization; cloud-init installs the agent. Registration is a separate credential-bearing operator step.
- Build checks out source, builds and smoke-tests the image, pushes through the ACR Private Endpoint using OIDC and `AcrPush`, then publishes digest metadata.
- Deploy uses a Microsoft-hosted Ubuntu agent. `AzureCLI@2` calls the ARM Run Command API; kubectl runs inside the private cluster. No direct hosted-agent connection to the private Kubernetes API or ACR is required for this stage.
- The service principal receives a custom cluster-scoped role with cluster read, Run Command and command-results read. It is an Entra application/service principal, not a user-assigned managed identity.
- AKS pulls the digest through Private Endpoint using kubelet `AcrPull`. The demo uses one Deployment and an internal ClusterIP Service. Port-forward through the private API provides operator HTTP access from the jump VM; ClusterIP is not a VNet-facing endpoint.

[Live command output and screenshots](../examples/azure/devops/build_and_deploy_aks/basic/README.md#verified-results--2026-10-15) confirm successful deployment, both built-in candidate roles failing, the custom role succeeding, and complete teardown. Historical run links refer to the subsequently deleted DevOps project.

### Azure Event-Driven Data Pipeline

Focus:

- API-driven Azure Functions ingestion
- API Management public route to `fninitiator`
- Event Hubs asynchronous buffer
- native Event Hub trigger binding into `fncollector`
- PostgreSQL Flexible Server delegated-subnet private persistence
- validation-only API Management route to `fnvalidator`
- no Service Connector Hub equivalent and no hand-authored API Management policy XML

### Azure Bulk Ingestion Pipeline

Focus:

- Blob Storage upload-driven Azure Functions ingestion
- Event Grid System Topic and subscription routing Blob Created events to `fnbulkload`
- `fnbulkload` reads uploaded JSON blobs and publishes records to Event Hubs
- Event Hubs asynchronous buffer
- native Event Hub trigger binding into `fncollector`
- PostgreSQL Flexible Server delegated-subnet private persistence
- validation-only API Management route to `fnvalidator`
- no Service Connector Hub equivalent, no API-driven ingestion path, and no `fninitiator`

### Azure Multiregion Compute Failover

Focus:

- stateless cross-region web failover
- two independent regional VNets
- one public Standard Load Balancer per region
- one VM Scale Set per region
- NAT Gateway egress for each private app subnet
- Azure Front Door Standard priority-based failover across the two public regional origins
- smaller standby capacity by default
- no cross-region VNet peering, VPN Gateway, WAF, Private Link origins, file replication, or database replication
- validation evidence in the basic example shows the Front Door endpoint serving `fk-primary-dev`, then serving `fk-standby-dev` after the primary VM Scale Set is scaled to zero

### Azure Database Private Access

Focus:

- one VNet with separate client, Bastion, and database-facing subnets
- PostgreSQL Flexible Server deployed with delegated-subnet private access or Private Endpoint access
- Private DNS Zone linked to the VNet for PostgreSQL name resolution
- PostgreSQL Private Endpoint using subresource `postgresqlServer` when the Private Endpoint variant is selected
- Azure Bastion for operator SSH access to the private validation host
- NSG-enforced Bastion-to-client SSH and client-to-PostgreSQL reachability boundaries
- lightweight validation host for proving private database access
- single-region PostgreSQL baseline without secure variant controls, other database engines, DR, app-to-data topology, or governance

### Azure SQL Private Access

Focus:

- one VNet with separate client, Bastion, and Private Endpoint subnets
- Azure SQL logical server deployed with public network access disabled
- Azure SQL Private Endpoint using subresource `sqlServer`
- Private DNS Zone `privatelink.database.windows.net` linked to the VNet
- Azure Bastion for operator SSH access to the private validation host
- NSG-enforced Bastion-to-client SSH and client-to-Private-Endpoint TCP `1433` reachability boundaries
- single-region Azure SQL baseline without Entra administrator, TDE CMK, diagnostics, DR, app-to-data topology, or governance

### Azure MySQL Private Access

Focus:

- one VNet with separate client, Bastion, and either delegated MySQL or Private Endpoint subnets
- MySQL Flexible Server deployed with delegated-subnet or Private Endpoint private access
- Private DNS Zone ending with `mysql.database.azure.com` for delegated subnet or `privatelink.mysql.database.azure.com` for Private Endpoint, linked to the VNet for MySQL name resolution
- Azure Bastion for operator SSH access to the private validation host
- NSG-enforced Bastion-to-client SSH and client-to-MySQL TCP `3306` reachability boundaries
- single-region MySQL baseline without secure variant controls, DR, app-to-data topology, or governance

### Azure Cosmos DB Private Access

Focus:

- one VNet with separate client, Bastion, and Private Endpoint subnets
- Cosmos DB SQL API account deployed with public network access disabled
- Cosmos DB Private Endpoint using subresource `Sql`
- Private DNS Zone `privatelink.documents.azure.com` linked to the VNet
- one SQL database and one SQL container
- Azure Bastion for operator SSH access to the private validation host
- NSG-enforced Bastion-to-client SSH and client-to-Private-Endpoint TCP `443` reachability boundaries
- single-region Cosmos DB SQL API baseline without local-auth disablement, data-plane RBAC assignments, managed identity, CMK, diagnostics, multi-region failover, app-to-data topology, or governance

### OCI DRG Cross-Region

Focus:

- cross-region VCN connectivity
- one DRG per region
- RPC-based remote peering
- explicit VCN-side and DRG-side route flow

### OCI LPG Local Peering

Focus:

- same-region VCN peering
- local route flow through LPGs
- private workloads
- private load balancer

### OCI DevOps Build-Only

Focus:

- OCI DevOps project composition
- GitHub connection backed by OCI Vault secret
- mirrored repository synchronization
- OCI managed build pipeline using reusable DevOps modules
- OCIR image artifact delivery

### OCI DevOps Build-And-Deploy-OKE

Focus:

- OCI DevOps build and deploy composition
- mirrored application and Helm repositories
- OKE cluster as the deployment target
- Helm chart delivery through OCIR
- optional cascade trigger from build pipeline into deploy pipeline
- public workload exposure through Kubernetes `Service` type `LoadBalancer`

### OCI Authenticated Serverless API

Focus:

- public API Gateway entry point
- private OCI Functions application
- custom authentication through a dedicated auth function
- protected backend function invocation behind the authorizer
- lightweight access-control-oriented serverless pattern without data services

### OCI BaseDB Private Access

`basedb_private_access` composes one PRIMARY VM DB system in an existing compartment with a private validation host and OCI Bastion Service. Two private subnets exclude default security lists, prohibit public IPs and Internet ingress, and use NAT/Service Gateway routing. Workload NSGs restrict TCP/1521 and database SSH to the client subnet; operator access is allow-listed at Bastion.

BaseDB uses ECPU/LVM and an explicit database version. Both `oci` and `oci.target` map to the workload-region provider. Password and SSH public key use separate runtime pattern inputs so the YAML topology remains known during planning. A managed SSH session follows a 600-second plugin readiness allowance; database port forwarding is an operator-created temporary session.

This is a paid, single-primary baseline. Same-region Data Guard has a separate pattern; cross-region DR belongs to the blueprint composition. See the [example](../examples/oci/database/basedb/private_access/basic/README.md) for traffic paths and limitations.

### OCI BaseDB Data Guard Same Region

[This pattern](../patterns/oci/basedb_data_guard_same_region/README.md) reuses the existing-compartment private client/Bastion model, adding a PRIMARY and physical STANDBY in one VCN and DB subnet. It selects different ADs when available, otherwise different FDs. EE, MAXIMUM_PERFORMANCE/ASYNC and ADG off are enforced. Both BaseDB provider aliases use the same region.

The six stateful DB NSG rules allow TCP/22 and TCP/1521 from the client subnet, TCP/1521 ingress and egress within the DB subnet, outbound TCP/443 to 0.0.0.0/0, and inbound ICMP type 3/code 4 from 0.0.0.0/0 for path MTU discovery. The private routes send regional OCI services through the Service Gateway and other HTTPS traffic through NAT. In Frankfurt, the default primary uses AD-3 when available and the standby uses the next AD (AD-1 for the three-AD deployment). Other regions default to the first and next AD. A single AD uses distinct fault domains. All VNICs remain private. OCI Bastion targets the validation client.

The Frankfurt deployment verified SQL access to both databases and redo apply on the physical standby. See the [example](../examples/oci/database/basedb/data_guard/same_region/basic/README.md) for traffic, costs, SQL results and cleanup.

### OCI ADB Private Access

Focus:

- one VCN with separate public client and private ADB subnets
- Autonomous Database Serverless deployed behind a private endpoint
- NSG-enforced SQL*Net reachability into the database subnet
- lightweight public validation host for proving private database access
- single-region private access pattern without DR or schema bootstrap

### OCI Multiregion Compute Failover

Focus:

- two OCI regions with asymmetric primary and standby capacity
- one DRG and one VCN per region
- cross-region RPC-based remote peering between both DRGs
- one public load balancer per region
- one instance pool per region
- OCI DNS Steering failover across the two public load balancer endpoints
- intentionally stateless public failover without storage or database replication

### OCI Event-Driven Data Pipeline

Focus:

- public API Gateway entry point
- private OCI Functions application
- initiator function publishing into OCI Streaming
- Service Connector Hub invoking the collector function
- Autonomous Database bootstrap and final persistence
- end-to-end asynchronous handoff from HTTP request to stored database record

### OCI Bulk Ingestion Pipeline

Focus:

- Object Storage bucket as the ingestion entry point
- OCI Events invoking the bulk loader function
- private OCI Functions application for bootstrap, bulk expansion, and collection
- OCI Streaming as the asynchronous fan-out buffer
- Service Connector Hub invoking the collector function
- Autonomous Database bootstrap and final persistence for uploaded records

## ⚖️ Why Thin Composition

This repository intentionally does not reimplement all networking, compute, DNS, firewall, or storage internals.

Those concerns stay inside dedicated modules where possible.  
The orchestrator is responsible for:

- payload normalization
- reference resolution
- static module wiring
- architecture-level composition

---

## ⚠️ Current Architectural Boundaries

Included today:

- Azure landing zone networking patterns
- Azure private endpoint pattern for Storage
- Azure firewall transit pattern
- Azure Functions event-driven and bulk ingestion pipeline patterns
- Azure multiregion compute failover pattern
- OCI DRG cross-region and LPG-based networking patterns
- OCI multiregion compute failover pattern
- OCI private ADB access pattern
- OCI DevOps build-only pattern
- OCI DevOps build-and-deploy-OKE pattern
- OCI authenticated serverless API pattern
- OCI bulk ingestion pipeline pattern
- OCI event-driven data pipeline pattern

Not yet treated as first-class pattern families:

- OCI file storage patterns
- OCI object storage patterns
- expanded OCI bastion service patterns beyond BaseDB
- OCI block volume patterns
- advanced multicloud premium blueprints in the private `foggykitchen-landing-zone-blueprint` repository
- enterprise governance overlays
- policy-as-code

## Hosted delivery to Container Apps

The hosted agent builds and tests the application, pushes to ACR Basic and records an immutable digest. Deploy passes that digest to the public Container App. The Consumption environment sends logs to its workspace. The example provisions its Azure Blob state backend first. Separate bootstrap state allows the operator to destroy and verify the workload before retiring the backend. See the [Container Apps example](../examples/azure/devops/build_and_deploy_container_apps/basic/README.md).

---

## 🪪 License

Licensed under the **Universal Permissive License (UPL), Version 1.0**.  
See [LICENSE](../LICENSE) for details.

---

© 2026 FoggyKitchen.com — *Cloud. Code. Clarity.*
