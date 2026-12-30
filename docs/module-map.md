# Module Map

This document maps the current repository patterns to the FoggyKitchen modules they compose.

---

## 🎯 Purpose

The goal of this map is to show how the repository turns individual modules into **coherent architecture patterns**.

---

## ☁️ Azure Core Modules

| Module | Role in the landing zone |
| --- | --- |
| `terraform-az-fk-vnet` | Network boundary |
| `terraform-az-fk-vnet-peering` | Connectivity contract |
| `terraform-az-fk-routing` | Traffic control and UDR layer |
| `terraform-az-fk-nsg` | Security boundary |
| `terraform-az-fk-public-ip` | Public identity for platform egress |
| `terraform-az-fk-natgw` | Outbound identity and egress boundary |
| `terraform-az-fk-bastion` | Secure operator access |
| `terraform-az-fk-private-dns` | Private name resolution layer |
| `terraform-az-fk-compute` | Workload layer |
| `terraform-az-fk-loadbalancer` | Public and private traffic entry contract |
| `terraform-az-fk-frontdoor` | Edge entry point and multiregion origin failover layer |
| `terraform-az-fk-frontdoor-waf-policy` | Optional Front Door WAF policy layer for later secure variants |
| `terraform-az-fk-storage` | Storage service layer |
| `terraform-az-fk-private-endpoint` | Private service exposure |
| `terraform-az-fk-firewall` | Central inspection and transit boundary |
| `terraform-az-fk-aks` | Azure Kubernetes Service cluster layer |
| `terraform-az-fk-acr` | Azure Container Registry service layer |
| `terraform-az-fk-devops` | DevOps project, source connection, Entra OIDC identity, ARM endpoint and variable groups |
| `terraform-az-fk-devops-pipeline` | YAML pipeline definition and endpoint/variable-group authorizations |
| `terraform-az-fk-function` | Azure Functions runtime and ZIP deployment layer |
| `terraform-az-fk-event-grid` | Azure resource event routing layer |
| `terraform-az-fk-event-hub` | Event Hubs namespace and asynchronous buffer layer |
| `terraform-az-fk-api-management` | Public API ingress and generated route-policy layer |
| `terraform-az-fk-container-apps` | Consumption environment and pipeline-managed app image |
| `terraform-az-fk-log-analytics` | Log Analytics workspace for Container Apps |
| `terraform-az-fk-managed-identity` | User-assigned identity layer |
| `terraform-az-fk-rbac` | Azure RBAC role assignment layer |
| `terraform-az-fk-pg` | PostgreSQL Flexible Server service layer |
| `terraform-az-fk-sql` | Azure SQL Database service layer |
| `terraform-az-fk-mysql` | MySQL Flexible Server service layer |
| `terraform-az-fk-cosmosdb` | Cosmos DB SQL API service layer |

---

## Azure Database Composition Summary

| Pattern | Database module | Private access modules | Current modes |
| --- | --- | --- | --- |
| `patterns/azure/postgresql_private_access` | `terraform-az-fk-pg` | `terraform-az-fk-private-dns`; `terraform-az-fk-private-endpoint` for Private Endpoint mode | delegated subnet, Private Endpoint |
| `patterns/azure/mysql_private_access` | `terraform-az-fk-mysql` | `terraform-az-fk-private-dns`; `terraform-az-fk-private-endpoint` for Private Endpoint mode | delegated subnet, Private Endpoint |
| `patterns/azure/sql_private_access` | `terraform-az-fk-sql` | `terraform-az-fk-private-dns`, `terraform-az-fk-private-endpoint` | Private Endpoint |
| `patterns/azure/cosmosdb_private_access` | `terraform-az-fk-cosmosdb` | `terraform-az-fk-private-dns`, `terraform-az-fk-private-endpoint` | Private Endpoint |

All Azure database private-access patterns also compose `terraform-az-fk-vnet`, `terraform-az-fk-nsg`, `terraform-az-fk-bastion`, and `terraform-az-fk-compute` for the self-contained network and validation host.

---

## 🧩 Azure Pattern Usage

### `patterns/azure/hub_spoke`

Uses:

- `terraform-az-fk-vnet`
- `terraform-az-fk-vnet-peering`
- `terraform-az-fk-nsg`
- `terraform-az-fk-public-ip`
- `terraform-az-fk-natgw`
- `terraform-az-fk-bastion`
- `terraform-az-fk-private-dns`
- `terraform-az-fk-compute`
- `terraform-az-fk-loadbalancer`

Optional by payload:

- `terraform-az-fk-routing`

### `patterns/azure/private_endpoint`

Uses:

- everything from `hub_spoke` indirectly
- `terraform-az-fk-storage`
- `terraform-az-fk-private-endpoint`
- optionally `terraform-az-fk-compute` a second time for `compute_storage_mounts`

Why the extra compute call:

- generic `hub_spoke` compute is storage-agnostic
- a consumer VM that mounts Azure Files needs Storage Account outputs
- the private endpoint pattern therefore creates that VM after Storage Account provisioning when `compute_storage_mounts` is enabled

### `patterns/azure/firewall_transit`

Uses:

- `terraform-az-fk-vnet`
- `terraform-az-fk-vnet-peering`
- `terraform-az-fk-routing`
- `terraform-az-fk-public-ip`
- `terraform-az-fk-firewall`
- `terraform-az-fk-compute`

### `patterns/azure/aks_basic`

Uses:

- `terraform-az-fk-vnet`
- `terraform-az-fk-nsg`
- `terraform-az-fk-routing`
- `terraform-az-fk-public-ip`
- `terraform-az-fk-natgw`
- `terraform-az-fk-bastion`
- `terraform-az-fk-aks`
- `terraform-az-fk-compute`

Focus:

- one VNet with an AKS node subnet, a jump subnet, and `AzureBastionSubnet`
- private AKS cluster through `terraform-az-fk-aks`
- empty route table association for AKS `userDefinedRouting`
- NAT Gateway egress for the AKS node and jump subnets
- subnet-associated NSGs for denied Internet inbound and Bastion-sourced SSH/RDP to the jump subnet
- one Azure Bastion host for operator SSH access to the private jump host
- lightweight jump host for private AKS API TCP `443` checks

### `patterns/azure/aks_private_acr`

Uses:

- `terraform-az-fk-vnet`
- `terraform-az-fk-nsg`
- `terraform-az-fk-routing`
- `terraform-az-fk-public-ip`
- `terraform-az-fk-natgw`
- `terraform-az-fk-bastion`
- `terraform-az-fk-aks`
- `terraform-az-fk-acr`
- `terraform-az-fk-private-dns`
- `terraform-az-fk-private-endpoint`
- `terraform-az-fk-compute`

Focus:

- one VNet with an AKS node subnet, a jump subnet, an ACR Private Endpoint subnet, and `AzureBastionSubnet`
- private AKS cluster through `terraform-az-fk-aks`
- ACR Premium registry through `terraform-az-fk-acr`
- ACR Private Endpoint through `terraform-az-fk-private-endpoint`
- Private DNS Zone `privatelink.azurecr.io` through `terraform-az-fk-private-dns`
- `AcrPull` role assignment to the AKS kubelet identity
- empty route table association for AKS `userDefinedRouting`
- NAT Gateway egress for the AKS node and jump subnets
- subnet-associated NSGs for denied Internet inbound and Bastion-sourced SSH/RDP to the jump subnet
- one Azure Bastion host for operator SSH access to the private jump host
- lightweight jump host for private AKS API and ACR TCP `443` checks

### `patterns/azure/devops_build_and_deploy_aks`

Directly composes the same infrastructure modules as `aks_private_acr` (listed above); it does not call that pattern. CI/CD additions:

| Module / resource | Selected version | Responsibility |
| --- | --- | --- |
| `terraform-az-fk-devops` | `v0.2.0` | Private project, GitHub source endpoint, Entra application/service principal, ARM OIDC endpoint and configuration group |
| `terraform-az-fk-devops-pipeline` | `v0.2.0` | Definition pointing to companion GitHub YAML; authorize its source/ARM endpoints and variable group |
| `terraform-az-fk-rbac` | `v0.1.4` | Pipeline `AcrPush` at ACR scope and custom Run Command role at cluster scope |
| `azurerm_role_definition` | AzureRM provider | Three-action Run Command role; no Kubernetes deployment stage resource |
| `azuredevops_agent_pool`, `azuredevops_agent_queue`, `azuredevops_pipeline_authorization` | Azure DevOps provider | Self-hosted pool, project queue and authorization for this pipeline only |
| `tls_private_key` in the example wrapper | TLS provider | Optional RSA-4096 key generation; public key passed separately to the pattern |

The existing compute module creates the shared jump/Build VM. Cloud-init installs Docker, Azure CLI, kubectl, the checksum-pinned agent and an interactive registration helper. The YAML owns Docker build/test/push, image metadata and the kubectl deploy script invoked through ARM. No Kubernetes or Helm provider is required by this pattern.

Key outputs are `aks`, `acr`, `network`, `bastion`, `jump_host`, `devops` and `build_agent`. The wrapper additionally exposes a sensitive generated private key when TLS generation is used. See the [example README](../examples/azure/devops/build_and_deploy_aks/basic/README.md) for verified commands and screenshots.

### `patterns/azure/devops_build_and_deploy_container_apps`

The flat pattern uses DevOps v0.2.0 and DevOps Pipeline v0.2.0 for the project, connections and scoped permissions. ACR v0.2.2, Managed Identity v0.1.0, RBAC v0.1.4, Log Analytics v1.0.0 and Container Apps v0.3.0 supply the runtime. The example’s separate AzureRM bootstrap owns the state resource group, storage account, blob container and operator role assignment. See the [Container Apps example](../examples/azure/devops/build_and_deploy_container_apps/basic/README.md).

### `patterns/azure/event_driven_data_pipeline`

Uses:

- `terraform-az-fk-vnet`
- `terraform-az-fk-nsg`
- `terraform-az-fk-private-dns`
- `terraform-az-fk-storage`
- `terraform-az-fk-managed-identity`
- `terraform-az-fk-rbac`
- `terraform-az-fk-event-hub`
- `terraform-az-fk-pg`
- `terraform-az-fk-function` v0.2.2
- `terraform-az-fk-api-management`

Focus:

- one VNet with a Functions integration subnet and a PostgreSQL delegated subnet
- one Function App ZIP package containing `fninitiator`, `fncollector`, and validation-only `fnvalidator`
- API Management routes to `fninitiator` and validation-only `fnvalidator`
- one Event Hub as the asynchronous buffer
- native Event Hub-triggered `fncollector` persistence into PostgreSQL Flexible Server
- no Service Connector Hub equivalent and no hand-authored API Management policy XML

### `patterns/azure/bulk_ingestion_pipeline`

Uses:

- `terraform-az-fk-vnet`
- `terraform-az-fk-nsg`
- `terraform-az-fk-private-dns`
- `terraform-az-fk-storage`
- `terraform-az-fk-managed-identity`
- `terraform-az-fk-rbac`
- `terraform-az-fk-event-hub`
- `terraform-az-fk-event-grid`
- `terraform-az-fk-pg`
- `terraform-az-fk-function` v0.2.2
- `terraform-az-fk-api-management`

Focus:

- one VNet with a Functions integration subnet and a PostgreSQL delegated subnet
- one private ingestion Blob container
- one Function App ZIP package containing `fnbulkload`, `fncollector`, and validation-only `fnvalidator`
- Event Grid Blob Created subscription to `fnbulkload`
- one Event Hub as the asynchronous buffer
- native Event Hub-triggered `fncollector` persistence into PostgreSQL Flexible Server
- API Management route to validation-only `fnvalidator`
- no Service Connector Hub equivalent and no API-driven ingestion entry point

### `patterns/azure/multiregion_compute_failover`

Uses:

- `terraform-az-fk-vnet`
- `terraform-az-fk-nsg`
- `terraform-az-fk-natgw`
- `terraform-az-fk-public-ip`
- `terraform-az-fk-loadbalancer`
- `terraform-az-fk-compute`
- `terraform-az-fk-frontdoor`

Focus:

- two independent regional VNets
- one regional public Load Balancer per site
- one VM Scale Set per site with primary capacity larger than standby by default
- NAT Gateway egress for each private app subnet
- Azure Front Door Standard priority-based failover between the two regional public origins
- no cross-region VNet peering or VPN Gateway because the basic failover path is edge-to-public-origin, not private inter-region routing
- no WAF policy in the basic parity port; `terraform-az-fk-frontdoor-waf-policy` is reserved for later secure variants

### `patterns/azure/postgresql_private_access`

Uses:

- `terraform-az-fk-vnet`
- `terraform-az-fk-private-dns`
- `terraform-az-fk-nsg`
- `terraform-az-fk-bastion`
- `terraform-az-fk-pg`
- `terraform-az-fk-private-endpoint`
- `terraform-az-fk-compute`

Focus:

- one VNet with a client subnet, `AzureBastionSubnet`, and either a delegated PostgreSQL subnet or Private Endpoint subnet
- PostgreSQL Flexible Server private access through delegated subnet and Private DNS, or Private Endpoint and Private DNS Zone Group
- public network access disabled and no PostgreSQL firewall rules
- one Azure Bastion host for operator SSH access to the private validation host
- one subnet-associated NSG for Bastion-to-validation-host SSH and PostgreSQL access from the client subnet
- lightweight validation host for private TCP `5432` checks

### `patterns/azure/sql_private_access`

Uses:

- `terraform-az-fk-vnet`
- `terraform-az-fk-private-dns`
- `terraform-az-fk-nsg`
- `terraform-az-fk-bastion`
- `terraform-az-fk-sql`
- `terraform-az-fk-private-endpoint`
- `terraform-az-fk-compute`

Focus:

- one VNet with a client subnet, `AzureBastionSubnet`, and Private Endpoint subnet
- Azure SQL logical server with public network access disabled and no firewall rules
- Azure SQL Private Endpoint using subresource `sqlServer`
- Private DNS Zone `privatelink.database.windows.net` linked to the VNet
- one Azure Bastion host for operator SSH access to the private validation host
- one subnet-associated NSG for Bastion-to-validation-host SSH and Azure SQL access from the client subnet
- lightweight validation host for private TCP `1433` checks

### `patterns/azure/mysql_private_access`

Uses:

- `terraform-az-fk-vnet`
- `terraform-az-fk-private-dns`
- `terraform-az-fk-nsg`
- `terraform-az-fk-bastion`
- `terraform-az-fk-mysql`
- `terraform-az-fk-private-endpoint`
- `terraform-az-fk-compute`

Focus:

- one VNet with a client subnet, `AzureBastionSubnet`, and either a delegated MySQL subnet or Private Endpoint subnet
- MySQL Flexible Server private access through delegated subnet and Private DNS, or Private Endpoint and Private DNS Zone Group
- public network access disabled and no MySQL firewall rules
- one Azure Bastion host for operator SSH access to the private validation host
- one subnet-associated NSG for Bastion-to-validation-host SSH and MySQL access from the client subnet
- lightweight validation host for private TCP `3306` checks

### `patterns/azure/cosmosdb_private_access`

Uses:

- `terraform-az-fk-vnet`
- `terraform-az-fk-private-dns`
- `terraform-az-fk-nsg`
- `terraform-az-fk-bastion`
- `terraform-az-fk-cosmosdb`
- `terraform-az-fk-private-endpoint`
- `terraform-az-fk-compute`

Focus:

- one VNet with a client subnet, `AzureBastionSubnet`, and Private Endpoint subnet
- Cosmos DB SQL API account with public network access disabled and no IP firewall rules
- Cosmos DB Private Endpoint using subresource `Sql`
- Private DNS Zone `privatelink.documents.azure.com` linked to the VNet
- one SQL database and one SQL container for validation
- one Azure Bastion host for operator SSH access to the private validation host
- one subnet-associated NSG for Bastion-to-validation-host SSH and Cosmos DB HTTPS access from the client subnet
- lightweight validation host for private DNS and TCP `443` checks

---

## ☁️ OCI Core Modules

| Module | Role in the landing zone |
| --- | --- |
| `terraform-oci-fk-vcn` | Network boundary |
| `terraform-oci-fk-nsg` | Subnet-adjacent security boundary |
| `terraform-oci-fk-lpg` | Same-region local peering |
| `terraform-oci-fk-drg` | Strategic routing and transit layer |
| `terraform-oci-fk-compute` | Workload layer |
| `terraform-oci-fk-loadbalancer` | Traffic entry and distribution contract |
| `terraform-oci-fk-dns-steering` | Multiregion DNS failover and traffic steering layer |
| `terraform-oci-fk-ocir` | OCI Container Registry repository layer |
| `terraform-oci-fk-oke` | Kubernetes platform layer |
| `terraform-oci-fk-policy` | IAM and dynamic-group policy layer |
| `terraform-oci-fk-api-gateway` | Public API ingress and route publishing layer |
| `terraform-oci-fk-function` | OCI Functions application and function packaging layer |
| `terraform-oci-fk-objectstorage` | Object Storage bucket and namespace-facing ingestion layer |
| `terraform-oci-fk-event` | OCI Events rule and action routing layer |
| `terraform-oci-fk-streaming` | Event buffer and stream pool layer |
| `terraform-oci-fk-sch` | Service Connector Hub event routing layer |
| `terraform-oci-fk-adb` | Autonomous Database persistence layer |
| `terraform-oci-fk-devops` | Shared OCI DevOps resources such as project, connection, repositories, artifacts, and deploy environments |
| `terraform-oci-fk-devops-pipeline` | Build and deploy pipeline graph layer |

---

## 🧩 OCI Pattern Usage

### `patterns/oci/drg_cross_region`

Uses:

- `terraform-oci-fk-vcn`
- `terraform-oci-fk-drg`

Why this pattern is narrower:

- it focuses on OCI-native cross-region DRG and RPC composition
- it intentionally leaves compute and load balancer concerns out of scope
- it maps more directly to the `terraform-oci-fk-drg` remote peering reference scenario

### `patterns/oci/lpg_local_peering`

Uses:

- `terraform-oci-fk-vcn`
- `terraform-oci-fk-lpg`
- `terraform-oci-fk-compute`
- `terraform-oci-fk-loadbalancer`

### `patterns/oci/postgresql_private_access`

| Module | Version | Responsibility |
| --- | --- | --- |
| `terraform-oci-fk-pg` | v0.2.0 | One DB system, Vault reference, optional reader and TLS metadata |
| `terraform-oci-fk-vcn` | v0.3.0 | Three private subnets, NAT and Service Gateway |
| `terraform-oci-fk-nsg` | v0.2.0 | DB and client rules |
| `terraform-oci-fk-compute` | v0.3.0 | Private SQL client with Bastion plugin |
| `terraform-oci-fk-bastion-service` | v0.2.0 | Endpoint and optional Managed SSH session |

Both examples use OpenTofu 1.11+, OCI >= 9.12.1 and < 10, and time >= 0.9 and < 1. IAM and Vault remain external.

### `patterns/oci/basedb_private_access`

| Module | Version | Responsibility |
| --- | --- | --- |
| `terraform-oci-fk-basedb` | v0.2.1 | PRIMARY DB system, DB Home/database/PDB and read-only PDB connection metadata; ECPU selects LVM internally; optional existing CMK with external IAM |
| `terraform-oci-fk-bastion-service` | v0.2.0 | Private endpoint and one optional managed SSH session |
| `terraform-oci-fk-compute` | v0.3.0 | Private OL9 client with Bastion plugin |
| `terraform-oci-fk-nsg` | v0.2.0 | DB/client ingress and egress rules |
| `terraform-oci-fk-vcn` | v0.3.0 | Private subnets, NAT and Service Gateway, minimal custom security lists |

Providers: OCI `>= 9.12.1, < 10.0.0`, time `>= 0.9.0, < 1.0.0`; the example also uses TLS `>= 4.0.0, < 5.0.0`. OpenTofu `>= 1.11.0`. BaseDB's required `oci.target` alias is mapped to the same workload provider as `oci`. No compartment module is used. The database version is an explicit required payload value. No second forwarding session or Data Guard is created by Terraform.

### `patterns/oci/basedb_data_guard_same_region`

| Module | Version | Responsibility |
| --- | --- | --- |
| `terraform-oci-fk-basedb` | v0.2.1 ×2 | PRIMARY + physical STANDBY association, read-only database/PDB metadata; optional PRIMARY CMK, default-off standby cleanup |
| `terraform-oci-fk-vcn` | v0.3.0 | One VCN, private client/DB subnets, NAT + all-services SGW; no IGW |
| `terraform-oci-fk-nsg` | v0.2.0 ×2 | Five client rules and six DB rules following reference example 02 |
| `terraform-oci-fk-compute` | v0.3.0 | Private OL9 client and Bastion plugin |
| `terraform-oci-fk-bastion-service` | v0.2.0 | Client-only Managed SSH |

OpenTofu `>= 1.11.0`; OCI `>= 9.12.1, < 10.0.0` (basic example pins `9.12.1`), time `>= 0.9.0, < 1.0.0`, example TLS `>= 4.0.0, < 5.0.0`. Both BaseDB modules map `oci.target = oci` in one workload region. The pattern creates no compartment, IAM, Vault, key or cross-region networking. CMK is PRIMARY-only, opt-in and not live-tested with DG. All pins are released tags. The [Frankfurt example](../examples/oci/database/basedb/data_guard/same_region/basic/README.md) records live verification with Oracle-managed encryption.

### `patterns/oci/adb_private_access`

Uses:

- `terraform-oci-fk-vcn`
- `terraform-oci-fk-nsg`
- `terraform-oci-fk-adb`
- `terraform-oci-fk-compute`

Focus:

- one public validation subnet and one private database subnet
- NSG-protected ADB private endpoint wiring
- lightweight public compute host for private SQL*Net reachability tests
- single-region private database access without DR, cloning, or schema bootstrap

### `patterns/oci/multiregion_compute_failover`

Uses:

- `terraform-oci-fk-vcn`
- `terraform-oci-fk-drg`
- `terraform-oci-fk-compute`
- `terraform-oci-fk-loadbalancer`
- `terraform-oci-fk-dns-steering`

Focus:

- primary and standby regional sites with separate OCI VCNs
- DRG remote peering to keep the sites network-connected
- one load balancer and one instance pool per site
- lightweight warm-standby sizing by payload
- OCI DNS Steering failover across the public load balancer endpoints
- public stateless DR pattern without storage or database replication

### `patterns/oci/devops_build_only`

Uses:

- `terraform-oci-fk-ocir`
- `terraform-oci-fk-policy`
- `terraform-oci-fk-devops`
- `terraform-oci-fk-devops-pipeline`

Focus:

- OCI DevOps project and GitHub connection
- mirrored source repository
- build pipeline with `build` and `deliver` stages
- Docker image artifact delivery into OCIR
- IAM policies for DevOps dynamic-group access to Vault, repos, and DevOps resources

### `patterns/oci/devops_build_and_deploy_oke`

Uses:

- `terraform-oci-fk-vcn`
- `terraform-oci-fk-oke`
- `terraform-oci-fk-ocir`
- `terraform-oci-fk-policy`
- `terraform-oci-fk-devops`
- `terraform-oci-fk-devops-pipeline`

Focus:

- dual mirrored repositories for app and Helm sources
- build pipeline for image build and Helm chart packaging
- optional cascade trigger from build pipeline into deploy pipeline
- OKE deploy environment and Helm deployment stage
- Kubernetes-side OCIR pull secret provisioning

### `patterns/oci/authenticated_serverless_api`

Uses:

- `terraform-oci-fk-vcn`
- `terraform-oci-fk-policy`
- `terraform-oci-fk-function`
- `terraform-oci-fk-api-gateway`

Focus:

- public API Gateway front door
- custom auth function for protected requests
- private backend function behind the authorizer
- lightweight serverless access pattern without persistence or async middleware

### `patterns/oci/event_driven_data_pipeline`

Uses:

- `terraform-oci-fk-vcn`
- `terraform-oci-fk-policy`
- `terraform-oci-fk-api-gateway`
- `terraform-oci-fk-function`
- `terraform-oci-fk-streaming`
- `terraform-oci-fk-sch`
- `terraform-oci-fk-adb`

Focus:

- public API Gateway entry point into a private Functions application
- initiator function publishing into OCI Streaming
- Service Connector Hub consuming the stream and invoking the collector
- ADB bootstrap function plus final persistence into Autonomous Database
- end-to-end asynchronous data flow from HTTP request to stored database record

### `patterns/oci/bulk_ingestion_pipeline`

Uses:

- `terraform-oci-fk-vcn`
- `terraform-oci-fk-policy`
- `terraform-oci-fk-function`
- `terraform-oci-fk-objectstorage`
- `terraform-oci-fk-event`
- `terraform-oci-fk-streaming`
- `terraform-oci-fk-sch`
- `terraform-oci-fk-adb`

Focus:

- bucket-driven ingestion without an HTTP entry point
- OCI Events invoking the bulk loader function on object creation
- bulk expansion into per-record messages in OCI Streaming
- Service Connector Hub invoking the collector function
- ADB bootstrap plus final persistence into Autonomous Database

---

## ⚠️ Current Gaps

The current module map does not yet include dedicated FoggyKitchen modules for:

- Azure ExpressRoute edge resources
- OCI FastConnect edge resources
- OCI interconnect-specific DRG edge abstractions
- advanced multicloud blueprint composition in the private `foggykitchen-landing-zone-blueprint` repository

Those are natural future expansion points for the module catalog and premium blueprint layer.


---

## 🪪 License

Licensed under the **Universal Permissive License (UPL), Version 1.0**.  
See [LICENSE](../LICENSE) for details.

---

© 2026 FoggyKitchen.com — *Cloud. Code. Clarity.*

## OCI v2.0.0 compatibility

OCI examples declare informational `compatibility` metadata in their YAML payloads. Provider/runtime constraints and pinned module sources in Terraform files are authoritative. See the [OCI provider 9 migration guide](oci-provider-9-migration.md).

## Release 2.1.0 module versions

Verified against `git ls-remote --tags --refs` on 2026-11-13.

| Module | Pinned version |
| --- | --- |
| `terraform-az-fk-acr` | `v0.2.2` |
| `terraform-az-fk-aks` | `v2.0.0` |
| `terraform-az-fk-api-management` | `v0.1.0` |
| `terraform-az-fk-bastion` | `v1.0.1` |
| `terraform-az-fk-compute` | `v0.4.1` |
| `terraform-az-fk-cosmosdb` | `v1.0.0` |
| `terraform-az-fk-devops` | `v0.2.0` |
| `terraform-az-fk-devops-pipeline` | `v0.2.0` |
| `terraform-az-fk-event-grid` | `v0.1.0` |
| `terraform-az-fk-event-hub` | `v0.1.0` |
| `terraform-az-fk-firewall` | `v0.2.1` |
| `terraform-az-fk-frontdoor` | `v0.1.0` |
| `terraform-az-fk-function` | `v0.1.0` |
| `terraform-az-fk-loadbalancer` | `v1.2.1` |
| `terraform-az-fk-container-apps` | `v0.3.0` |
| `terraform-az-fk-log-analytics` | `v1.0.0` |
| `terraform-az-fk-managed-identity` | `v0.1.0` |
| `terraform-az-fk-mysql` | `v1.0.0` |
| `terraform-az-fk-natgw` | `v1.1.1` |
| `terraform-az-fk-nsg` | `v1.0.1` |
| `terraform-az-fk-pg` | `v1.0.1` |
| `terraform-az-fk-private-dns` | `v1.0.1` |
| `terraform-az-fk-private-endpoint` | `v1.0.1` |
| `terraform-az-fk-public-ip` | `v1.0.1` |
| `terraform-az-fk-rbac` | `v0.1.4` |
| `terraform-az-fk-routing` | `v0.4.3` |
| `terraform-az-fk-sql` | `v1.0.0` |
| `terraform-az-fk-storage` | `v1.1.0` |
| `terraform-az-fk-vnet` | `v0.1.2` |
| `terraform-az-fk-vnet-peering` | `v0.1.1` |
| `terraform-oci-fk-adb` | `v2.0.0` |
| `terraform-oci-fk-api-gateway` | `v0.2.0` |
| `terraform-oci-fk-compute` | `v0.3.0` |
| `terraform-oci-fk-devops` | `v0.2.0` |
| `terraform-oci-fk-devops-pipeline` | `v0.2.0` |
| `terraform-oci-fk-dns-steering` | `v0.2.0` |
| `terraform-oci-fk-drg` | `v0.5.0` |
| `terraform-oci-fk-event` | `v0.2.0` |
| `terraform-oci-fk-function` | `v2.0.1` |
| `terraform-oci-fk-loadbalancer` | `v2.0.0` |
| `terraform-oci-fk-lpg` | `v0.2.0` |
| `terraform-oci-fk-nsg` | `v0.2.0` |
| `terraform-oci-fk-objectstorage` | `v0.2.0` |
| `terraform-oci-fk-ocir` | `v0.2.0` |
| `terraform-oci-fk-oke` | `v0.4.0` |
| `terraform-oci-fk-policy` | `v0.2.0` |
| `terraform-oci-fk-sch` | `v0.2.0` |
| `terraform-oci-fk-streaming` | `v0.2.0` |
| `terraform-oci-fk-vcn` | `v0.3.0` |
