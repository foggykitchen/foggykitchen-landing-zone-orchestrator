# FoggyKitchen Landing Zone Orchestrator

**v2.6.0 draft** adds OCI Database with PostgreSQL [single-node private access](examples/oci/database/postgresql/private_access/basic/) and [same-region HA](examples/oci/database/postgresql/high_availability/same_region/basic/). [Verification and release notes](docs/release-v2.6.0.md).

**v2.5.1** fixes Container Apps workload profile drift. Live plans before and after pipeline run #11 both returned exit 0. [Release notes](docs/release-v2.5.1.md).

**v2.5.0** adds [Azure DevOps build and deploy to Container Apps](examples/azure/devops/build_and_deploy_container_apps/basic/README.md) with hosted agents, workload identity federation and digest deployment. [Release notes](docs/release-v2.5.0.md).

**v2.4.0** adds [same-region OCI BaseDB Data Guard](examples/oci/database/basedb/data_guard/same_region/basic/README.md). The Frankfurt deployment verified private SQL access, redo apply and cleanup. See the [release notes](docs/release-v2.4.0.md).

**v2.2.0** adds [OCI BaseDB private access](examples/oci/database/basedb/private_access/basic/README.md) with OCI Bastion Service. Live validation covers Managed SSH, database TCP/1521 reachability and cleanup. See [release notes](docs/release-v2.2.0.md).

OCI patterns in **v2.0.0** require `oracle/oci >= 9.12.1, < 10.0.0` and OpenTofu `>= 1.11.0`. This is a breaking upgrade from OCI 6: run `tofu init -upgrade` and review the plan. See [migration and validation details](docs/oci-provider-9-migration.md).

FoggyKitchen Landing Zone Orchestrator is a reference architecture layer built on top of public **Terraform / OpenTofu modules** from the FoggyKitchen ecosystem for **Azure** and **OCI**.

It demonstrates how reusable infrastructure modules can be composed into opinionated landing zone patterns: hub-and-spoke networking, private-first compute, private endpoints, Azure private AKS basics, Azure private database access, Azure Front Door multiregion failover, DRG cross-region remote peering, local peering, private DNS, firewall-based transit, and OCI multiregion failover.
It also shows how the same orchestration model can be extended into OCI ADB and BaseDB private access, Azure DevOps delivery to AKS and Container Apps, OCI DevOps delivery patterns, and OCI Functions patterns built from reusable FoggyKitchen modules.

This repository is a reference implementation and educational architecture pattern.  
It is **not** a drop-in enterprise landing zone product.  
Review security, governance, compliance, identity, networking, and operational requirements before using it in production.

Support expectations are documented in [SUPPORT.md](SUPPORT.md).

---

## 🎯 Purpose

The goal of this repository is to provide a **clear, educational, and architecture-aware orchestration layer** for landing zone composition:

- YAML-driven **Architecture-as-Payload**
- Static, reviewable Terraform / OpenTofu module composition
- Thin orchestration instead of a giant generic supermodule
- Reusable patterns across Azure and OCI
- A clean reference base for courses, demos, and future examples

This repository is **not** trying to replace Azure CAF or full enterprise landing zone frameworks.  
It is a **learning-first, composition-first reference implementation**.

---

## ✨ What the repository does

Depending on the selected pattern and payload, the repository can compose:

- Azure hub-and-spoke landing zones
- Azure private endpoint landing zones
- Azure firewall transit landing zones
- Azure private AKS basic landing zones
- Azure private AKS plus private ACR landing zones
- Azure DevOps hosted CI/CD to public ACR Basic and Container Apps Consumption
- Azure DevOps CI/CD to private AKS and ACR, with OIDC and a self-hosted Build agent
- Azure Functions event-driven data landing zones with API Management, Event Hubs, and PostgreSQL
- Azure Functions bulk ingestion landing zones with Blob Storage, Event Grid, Event Hubs, and PostgreSQL
- Azure multiregion compute failover patterns with Front Door and regional Load Balancers
- Azure PostgreSQL Flexible Server private-access landing zones with delegated subnet or Private Endpoint
- Azure Database for MySQL Flexible Server private-access landing zones with delegated subnet or Private Endpoint
- Azure SQL Database private-access landing zones with Private Endpoint
- Azure Cosmos DB SQL API private-access landing zones with Private Endpoint
- OCI DRG cross-region landing zones
- OCI same-region LPG local peering landing zones
- OCI multiregion compute failover patterns
- OCI private Base Database VM systems with Bastion Service and optional same-region high availability through a separate Data Guard pattern
- OCI Database with PostgreSQL private access and same-region HA through one shared pattern
- OCI private Autonomous Database patterns
- OCI DevOps build and deploy patterns
- OCI OKE deployment target patterns
- OCI authenticated serverless API patterns
- OCI Functions-based event-driven data patterns
- OCI bulk ingestion pipelines
- Private-first compute placement
- Private DNS integration
- Internal load balancing
- Storage plus private endpoint service exposure

The repository intentionally does **not** aim to provide:

- a giant multi-cloud supermodule
- dynamic module source selection from YAML
- enterprise governance, policy, or RBAC frameworks
- production-readiness guarantees without review

Each architecture remains **explicit, static, and understandable**.

---

## 🧠 Architecture-as-Payload

The core idea is simple:

1. A YAML payload describes architecture intent.
2. Terraform / OpenTofu decodes that payload.
3. Static FoggyKitchen module calls implement the selected pattern.

The payload controls naming, topology, feature flags, CIDR ranges, subnet intent, routing intent, and workload placement. Module sources remain explicit and static in HCL.

Minimal example:

```yaml
landing_zone:
  name: fk-azure-lz-dev
  environment: dev

cloud:
  provider: azure
  location: westeurope

architecture:
  topology: hub_spoke
  access_model: private_first
  routing_model: none
  security_model: deny_by_default

features:
  vnet_peering: true
  nsg: true
  compute: false

networking:
  hub:
    name: vnet-fk-hub-dev
    address_space:
      - 10.10.0.0/16
    subnets:
      shared:
        name: snet-fk-shared-services
        cidr: 10.10.1.0/24
  spokes:
    app:
      name: vnet-fk-app-dev
      address_space:
        - 10.20.0.0/16
      subnets:
        backend:
          name: snet-fk-app-backend
          cidr: 10.20.2.0/24
```

See the runnable payloads under [examples/](examples/) for complete provider, variable, and validation context.

---

## 📂 Repository Structure

```bash
foggykitchen-landing-zone-orchestrator/
├── docs/
├── examples/
│   ├── azure/
│   │   ├── README.md
│   │   ├── aks/
│   │   │   ├── basic/
│   │   │   ├── private_acr/
│   │   │   └── firewall_transit_basic/
│   │   ├── database/
│   │   │   ├── postgresql/
│   │   │   │   └── private_access/
│   │   │   │       ├── delegated_subnet/
│   │   │   │       └── private_endpoint/
│   │   │   ├── mysql/
│   │   │   │   └── private_access/
│   │   │   │       ├── delegated_subnet/
│   │   │   │       └── private_endpoint/
│   │   │   ├── cosmosdb/
│   │   │   │   └── private_access/
│   │   │   │       └── private_endpoint/
│   │   │   └── sql/
│   │   │       └── private_access/
│   │   │           └── private_endpoint/
│   │   ├── devops/
│   │   │   ├── build_and_deploy_aks/
│   │   │   │   └── basic/
│   │   │   └── build_and_deploy_container_apps/
│   │   │       └── basic/
│   │   ├── functions/
│   │   │   ├── bulk_ingestion_pipeline/
│   │   │   │   └── basic/
│   │   │   └── event_driven_data_pipeline/
│   │   │       └── basic/
│   │   ├── multiregion/
│   │   │   └── compute_failover/
│   │   │       └── basic/
│   │   └── networking/
│   │       ├── README.md
│   │       ├── firewall_transit/
│   │       │   └── basic/
│   │       ├── hub_spoke/
│   │       │   ├── README.md
│   │       │   ├── basic/
│   │       │   └── routing/
│   │       └── private_endpoint/
│   │           └── storage_private_link/
│   ├── oci/
│   │   ├── README.md
│   │   ├── database/
│   │   │   ├── postgresql/
│   │   │   │   ├── private_access/
│   │   │   │   │   └── basic/
│   │   │   │   └── high_availability/
│   │   │   │       └── same_region/
│   │   │   │           └── basic/
│   │   │   └── basedb/
│   │   │       ├── private_access/
│   │   │       │   └── basic/
│   │   │       └── data_guard/
│   │   │           └── same_region/
│   │   │               └── basic/
│   │   ├── adb/
│   │   │   └── private_access/
│   │   │       └── basic/
│   │   ├── devops/
│   │   │   ├── build_and_deploy_oke/
│   │   │   │   └── basic/
│   │   │   └── build_only/
│   │   │       └── basic/
│   │   ├── functions/
│   │   │   ├── authenticated_serverless_api/
│   │   │   │   └── basic/
│   │   │   ├── bulk_ingestion_pipeline/
│   │   │   │   └── basic/
│   │   │   └── event_driven_data_pipeline/
│   │   │       └── basic/
│   │   ├── multiregion/
│   │   │   └── compute_failover/
│   │   │       └── basic/
│   │   └── networking/
│   │       ├── README.md
│   │       ├── drg_cross_region/
│   │       │   └── basic/
│   │       └── lpg_local_peering/
│   │           └── basic/
│   └── multicloud/
│       ├── README.md
│       └── interconnect/
│           └── README.md
├── patterns/
│   ├── azure/
│   │   ├── aks_basic/
│   │   ├── aks_private_acr/
│   │   ├── devops_build_and_deploy_aks/
│   │   ├── devops_build_and_deploy_container_apps/
│   │   ├── postgresql_private_access/
│   │   ├── mysql_private_access/
│   │   ├── cosmosdb_private_access/
│   │   ├── sql_private_access/
│   │   ├── bulk_ingestion_pipeline/
│   │   ├── event_driven_data_pipeline/
│   │   ├── firewall_transit/
│   │   ├── hub_spoke/
│   │   ├── multiregion_compute_failover/
│   │   └── private_endpoint/
│   ├── oci/
│       ├── basedb_data_guard_same_region/
│       ├── basedb_private_access/
│       ├── postgresql_private_access/
│       ├── adb_private_access/
│       ├── authenticated_serverless_api/
│       ├── devops_build_and_deploy_oke/
│       ├── devops_build_only/
│       ├── bulk_ingestion_pipeline/
│       ├── event_driven_data_pipeline/
│       ├── drg_cross_region/
│       ├── lpg_local_peering/
│       └── multiregion_compute_failover/
│   └── multicloud/
│       └── README.md
├── scripts/
├── LICENSE
└── README.md
```

---

## 🚀 Implemented Patterns

Currently implemented:

- [examples/azure/networking/hub_spoke/basic](examples/azure/networking/hub_spoke/basic/README.md)
- [examples/azure/networking/hub_spoke/routing](examples/azure/networking/hub_spoke/routing/README.md)
- [examples/azure/networking/firewall_transit/basic](examples/azure/networking/firewall_transit/basic/README.md)
- [examples/azure/networking/private_endpoint/storage_private_link](examples/azure/networking/private_endpoint/storage_private_link/README.md)
- [examples/azure/aks/basic](examples/azure/aks/basic/README.md)
- [examples/azure/aks/private_acr](examples/azure/aks/private_acr/README.md)
- [Hosted build and deploy to Container Apps](examples/azure/devops/build_and_deploy_container_apps/basic/README.md)
- [examples/azure/devops/build_and_deploy_aks/basic](examples/azure/devops/build_and_deploy_aks/basic/README.md)
- [examples/azure/functions/bulk_ingestion_pipeline/basic](examples/azure/functions/bulk_ingestion_pipeline/basic/README.md)
- [examples/azure/functions/event_driven_data_pipeline/basic](examples/azure/functions/event_driven_data_pipeline/basic/README.md)
- [examples/azure/multiregion/compute_failover/basic](examples/azure/multiregion/compute_failover/basic/README.md)
- [examples/azure/database/postgresql/private_access/delegated_subnet](examples/azure/database/postgresql/private_access/delegated_subnet/README.md)
- [examples/azure/database/postgresql/private_access/private_endpoint](examples/azure/database/postgresql/private_access/private_endpoint/README.md)
- [examples/azure/database/mysql/private_access/delegated_subnet](examples/azure/database/mysql/private_access/delegated_subnet/README.md)
- [examples/azure/database/cosmosdb/private_access/private_endpoint](examples/azure/database/cosmosdb/private_access/private_endpoint/README.md)
- [examples/azure/database/sql/private_access/private_endpoint](examples/azure/database/sql/private_access/private_endpoint/README.md)
- [examples/oci/networking/drg_cross_region/basic](examples/oci/networking/drg_cross_region/basic/README.md)
- [examples/oci/networking/lpg_local_peering/basic](examples/oci/networking/lpg_local_peering/basic/README.md)
- [examples/oci/multiregion/compute_failover/basic](examples/oci/multiregion/compute_failover/basic/README.md)
- [OCI PostgreSQL private access](examples/oci/database/postgresql/private_access/basic/)
- [OCI PostgreSQL same-region HA](examples/oci/database/postgresql/high_availability/same_region/basic/)
- [Same-region BaseDB Data Guard](examples/oci/database/basedb/data_guard/same_region/basic/README.md)
- [examples/oci/database/basedb/private_access/basic](examples/oci/database/basedb/private_access/basic)
- [examples/oci/adb/private_access/basic](examples/oci/adb/private_access/basic/README.md)
- [examples/oci/devops/build_only/basic](examples/oci/devops/build_only/basic/README.md)
- [examples/oci/devops/build_and_deploy_oke/basic](examples/oci/devops/build_and_deploy_oke/basic/README.md)
- [examples/oci/functions/authenticated_serverless_api/basic](examples/oci/functions/authenticated_serverless_api/basic/README.md)
- [examples/oci/functions/bulk_ingestion_pipeline/basic](examples/oci/functions/bulk_ingestion_pipeline/basic/README.md)
- [examples/oci/functions/event_driven_data_pipeline/basic](examples/oci/functions/event_driven_data_pipeline/basic/README.md)

Shared orchestration patterns:

- [patterns/README.md](patterns/README.md)
- [patterns/azure/hub_spoke](patterns/azure/hub_spoke)
- [patterns/azure/firewall_transit](patterns/azure/firewall_transit)
- [patterns/azure/private_endpoint](patterns/azure/private_endpoint)
- [patterns/azure/aks_basic](patterns/azure/aks_basic)
- [patterns/azure/aks_private_acr](patterns/azure/aks_private_acr)
- [patterns/azure/devops_build_and_deploy_aks](patterns/azure/devops_build_and_deploy_aks)
- [patterns/azure/devops_build_and_deploy_container_apps](patterns/azure/devops_build_and_deploy_container_apps)
- [patterns/azure/bulk_ingestion_pipeline](patterns/azure/bulk_ingestion_pipeline)
- [patterns/azure/event_driven_data_pipeline](patterns/azure/event_driven_data_pipeline)
- [patterns/azure/multiregion_compute_failover](patterns/azure/multiregion_compute_failover)
- [patterns/azure/postgresql_private_access](patterns/azure/postgresql_private_access)
- [patterns/azure/mysql_private_access](patterns/azure/mysql_private_access)
- [patterns/azure/cosmosdb_private_access](patterns/azure/cosmosdb_private_access)
- [patterns/azure/sql_private_access](patterns/azure/sql_private_access)
- [patterns/oci/drg_cross_region](patterns/oci/drg_cross_region)
- [patterns/oci/lpg_local_peering](patterns/oci/lpg_local_peering)
- [patterns/oci/multiregion_compute_failover](patterns/oci/multiregion_compute_failover)
- [patterns/oci/postgresql_private_access](patterns/oci/postgresql_private_access/)
- [patterns/oci/basedb_data_guard_same_region](patterns/oci/basedb_data_guard_same_region)
- [patterns/oci/basedb_private_access](patterns/oci/basedb_private_access)
- [patterns/oci/adb_private_access](patterns/oci/adb_private_access)
- [patterns/oci/devops_build_only](patterns/oci/devops_build_only)
- [patterns/oci/devops_build_and_deploy_oke](patterns/oci/devops_build_and_deploy_oke)
- [patterns/oci/authenticated_serverless_api](patterns/oci/authenticated_serverless_api)
- [patterns/oci/bulk_ingestion_pipeline](patterns/oci/bulk_ingestion_pipeline)
- [patterns/oci/event_driven_data_pipeline](patterns/oci/event_driven_data_pipeline)

---

## Azure Container Apps CI/CD

The hosted Build stage pushes to ACR Basic. Deploy updates a single Container App by digest using workload identity federation. Run #11 served the tested page over HTTPS. Declaring the Consumption profile on the environment and app produced clean plans before and after deployment. The example records both cleanup stages and includes six screenshots. [Example and verification](examples/azure/devops/build_and_deploy_container_apps/basic/README.md)

## Azure AKS Coverage

The public orchestrator includes focused Azure AKS teaser-tier patterns for single-region private clusters and a separate DevOps pattern for image build, push and deployment. It keeps the network self-contained instead of reusing the broader hub-spoke or firewall-transit patterns.

Current Azure AKS examples:

- Private AKS basic baseline with Azure Bastion operator access and NAT Gateway egress: [examples/azure/aks/basic](examples/azure/aks/basic/README.md)
- Private AKS plus private ACR baseline with ACR Private Endpoint access: [examples/azure/aks/private_acr](examples/azure/aks/private_acr/README.md)
- Azure DevOps build and deploy to private AKS: [examples/azure/devops/build_and_deploy_aks/basic](examples/azure/devops/build_and_deploy_aks/basic/README.md)

| Scenario | Pattern | Network shape | Validation path |
| --- | --- | --- | --- |
| Private AKS basic | `patterns/azure/aks_basic` | one VNet with AKS node, jump, and `AzureBastionSubnet` subnets | Azure Bastion to private jump host, then private AKS API DNS and TCP `443` checks |
| Private AKS plus private ACR | `patterns/azure/aks_private_acr` | one VNet with AKS node, jump, ACR Private Endpoint, and `AzureBastionSubnet` subnets | Azure Bastion to private jump host, then private AKS API and ACR DNS/TCP `443` checks |
| Azure DevOps build and deploy AKS | `patterns/azure/devops_build_and_deploy_aks` | private AKS/ACR shape, with the jump VM also serving as Build agent | self-hosted Build pushes through Private Endpoint; Microsoft-hosted Deploy uses ARM Run Command and kubectl |

The CI/CD example has live evidence for apply, successful image push and rollout, negative RBAC trials, application HTTP access through port-forward, and complete teardown. See its README for commands and screenshots. The service remains internal (`ClusterIP`).

These public patterns deliberately exclude Azure Firewall transit, customer-managed keys, additional node pools, autoscaling, diagnostics, multi-region, and DR. Those concerns belong in the premium `aks_firewall_transit` blueprint tier.

The public examples tree includes a placeholder for the premium AKS firewall-transit blueprint at [examples/azure/aks/firewall_transit_basic](examples/azure/aks/firewall_transit_basic/README.md). The implementation lives in the private `foggykitchen-landing-zone-blueprint` repository and requires a [FoggyKitchen Professional+ subscription](https://foggykitchen.com/membership).

---

## Azure Database Coverage

The public orchestrator includes focused, single-region Azure private database landing-zone patterns. Each pattern keeps networking self-contained instead of reusing the full hub-spoke pattern, and uses Azure Bastion for operator access to a private validation host.

Current Azure database examples:

- PostgreSQL Flexible Server with delegated-subnet private access: [examples/azure/database/postgresql/private_access/delegated_subnet](examples/azure/database/postgresql/private_access/delegated_subnet/README.md)
- PostgreSQL Flexible Server with Private Endpoint access: [examples/azure/database/postgresql/private_access/private_endpoint](examples/azure/database/postgresql/private_access/private_endpoint/README.md)
- MySQL Flexible Server with delegated-subnet private access: [examples/azure/database/mysql/private_access/delegated_subnet](examples/azure/database/mysql/private_access/delegated_subnet/README.md)
- MySQL Flexible Server with Private Endpoint access: [examples/azure/database/mysql/private_access/private_endpoint](examples/azure/database/mysql/private_access/private_endpoint/README.md)
- Azure SQL Database with Private Endpoint access: [examples/azure/database/sql/private_access/private_endpoint](examples/azure/database/sql/private_access/private_endpoint/README.md)
- Cosmos DB SQL API with Private Endpoint access: [examples/azure/database/cosmosdb/private_access/private_endpoint](examples/azure/database/cosmosdb/private_access/private_endpoint/README.md)

| Engine | Pattern | Private access mode | Service-specific network target |
| --- | --- | --- | --- |
| PostgreSQL Flexible Server | `patterns/azure/postgresql_private_access` | delegated subnet | `Microsoft.DBforPostgreSQL/flexibleServers` delegation |
| PostgreSQL Flexible Server | `patterns/azure/postgresql_private_access` | Private Endpoint | `postgresqlServer` subresource with `privatelink.postgres.database.azure.com` |
| MySQL Flexible Server | `patterns/azure/mysql_private_access` | delegated subnet | `Microsoft.DBforMySQL/flexibleServers` delegation |
| MySQL Flexible Server | `patterns/azure/mysql_private_access` | Private Endpoint | `mysqlServer` subresource with `privatelink.mysql.database.azure.com` |
| Azure SQL Database | `patterns/azure/sql_private_access` | Private Endpoint | `sqlServer` subresource with `privatelink.database.windows.net` |
| Cosmos DB SQL API | `patterns/azure/cosmosdb_private_access` | Private Endpoint | `Sql` subresource with `privatelink.documents.azure.com` |

These patterns compose the database module with only the infrastructure required for private validation:

- `terraform-az-fk-vnet`
- `terraform-az-fk-private-dns`
- `terraform-az-fk-nsg`
- `terraform-az-fk-bastion`
- `terraform-az-fk-compute`
- `terraform-az-fk-private-endpoint` where the engine uses Private Endpoint mode
- the engine-specific database module: `terraform-az-fk-pg`, `terraform-az-fk-mysql`, `terraform-az-fk-sql`, or `terraform-az-fk-cosmosdb`

Secure variants, additional engine modes, multi-region replication or failover, app-to-data hub-spoke topologies, centralized inspection, schema bootstrap, and governance are intentionally outside this public pattern tier.

---

## 🔒 Advanced Blueprints

The public orchestrator repository is intentionally focused on **single-cloud reference patterns**.

Advanced multicloud implementations, including OCI-Azure interconnect scenarios, are being moved to the private:

- `foggykitchen-landing-zone-blueprint`

repository.

That code is **not part of the free public distribution** of this repository. The goal is to keep the open repo clean and educational while reserving the most advanced cross-cloud scenarios for future monetization.

---

## 🧩 Module Composition

The repository composes FoggyKitchen building blocks such as:

- [terraform-az-fk-vnet](https://github.com/foggykitchen/terraform-az-fk-vnet)
- [terraform-az-fk-vnet-peering](https://github.com/foggykitchen/terraform-az-fk-vnet-peering)
- [terraform-az-fk-routing](https://github.com/foggykitchen/terraform-az-fk-routing)
- [terraform-az-fk-nsg](https://github.com/foggykitchen/terraform-az-fk-nsg)
- [terraform-az-fk-public-ip](https://github.com/foggykitchen/terraform-az-fk-public-ip)
- [terraform-az-fk-natgw](https://github.com/foggykitchen/terraform-az-fk-natgw)
- [terraform-az-fk-bastion](https://github.com/foggykitchen/terraform-az-fk-bastion)
- [terraform-az-fk-private-dns](https://github.com/foggykitchen/terraform-az-fk-private-dns)
- [terraform-az-fk-compute](https://github.com/foggykitchen/terraform-az-fk-compute)
- [terraform-az-fk-loadbalancer](https://github.com/foggykitchen/terraform-az-fk-loadbalancer)
- [terraform-az-fk-frontdoor](https://github.com/foggykitchen/terraform-az-fk-frontdoor)
- [terraform-az-fk-storage](https://github.com/foggykitchen/terraform-az-fk-storage)
- [terraform-az-fk-private-endpoint](https://github.com/foggykitchen/terraform-az-fk-private-endpoint)
- [terraform-az-fk-firewall](https://github.com/foggykitchen/terraform-az-fk-firewall)
- [terraform-az-fk-aks](https://github.com/foggykitchen/terraform-az-fk-aks)
- [terraform-az-fk-acr](https://github.com/foggykitchen/terraform-az-fk-acr)
- [terraform-az-fk-container-apps](https://github.com/foggykitchen/terraform-az-fk-container-apps)
- [terraform-az-fk-log-analytics](https://github.com/foggykitchen/terraform-az-fk-log-analytics)
- [terraform-az-fk-devops](https://github.com/foggykitchen/terraform-az-fk-devops)
- [terraform-az-fk-devops-pipeline](https://github.com/foggykitchen/terraform-az-fk-devops-pipeline)
- [terraform-az-fk-function](https://github.com/foggykitchen/terraform-az-fk-function)
- [terraform-az-fk-event-grid](https://github.com/foggykitchen/terraform-az-fk-event-grid)
- [terraform-az-fk-event-hub](https://github.com/foggykitchen/terraform-az-fk-event-hub)
- [terraform-az-fk-api-management](https://github.com/foggykitchen/terraform-az-fk-api-management)
- [terraform-az-fk-managed-identity](https://github.com/foggykitchen/terraform-az-fk-managed-identity)
- [terraform-az-fk-rbac](https://github.com/foggykitchen/terraform-az-fk-rbac)
- [terraform-az-fk-pg](https://github.com/foggykitchen/terraform-az-fk-pg)
- [terraform-az-fk-sql](https://github.com/foggykitchen/terraform-az-fk-sql)
- [terraform-az-fk-mysql](https://github.com/foggykitchen/terraform-az-fk-mysql)
- [terraform-az-fk-cosmosdb](https://github.com/foggykitchen/terraform-az-fk-cosmosdb)
- [terraform-oci-fk-vcn](https://github.com/foggykitchen/terraform-oci-fk-vcn)
- [terraform-oci-fk-nsg](https://github.com/foggykitchen/terraform-oci-fk-nsg)
- [terraform-oci-fk-lpg](https://github.com/foggykitchen/terraform-oci-fk-lpg)
- [terraform-oci-fk-drg](https://github.com/foggykitchen/terraform-oci-fk-drg)
- [terraform-oci-fk-compute](https://github.com/foggykitchen/terraform-oci-fk-compute)
- [terraform-oci-fk-loadbalancer](https://github.com/foggykitchen/terraform-oci-fk-loadbalancer)
- [terraform-oci-fk-dns-steering](https://github.com/foggykitchen/terraform-oci-fk-dns-steering)
- [terraform-oci-fk-ocir](https://github.com/foggykitchen/terraform-oci-fk-ocir)
- [terraform-oci-fk-oke](https://github.com/foggykitchen/terraform-oci-fk-oke)
- [terraform-oci-fk-policy](https://github.com/foggykitchen/terraform-oci-fk-policy)
- [terraform-oci-fk-devops](https://github.com/foggykitchen/terraform-oci-fk-devops)
- [terraform-oci-fk-devops-pipeline](https://github.com/foggykitchen/terraform-oci-fk-devops-pipeline)
- [terraform-oci-fk-api-gateway](https://github.com/foggykitchen/terraform-oci-fk-api-gateway)
- [terraform-oci-fk-function](https://github.com/foggykitchen/terraform-oci-fk-function)
- [terraform-oci-fk-objectstorage](https://github.com/foggykitchen/terraform-oci-fk-objectstorage)
- [terraform-oci-fk-event](https://github.com/foggykitchen/terraform-oci-fk-event)
- [terraform-oci-fk-streaming](https://github.com/foggykitchen/terraform-oci-fk-streaming)
- [terraform-oci-fk-sch](https://github.com/foggykitchen/terraform-oci-fk-sch)
- [terraform-oci-fk-adb](https://github.com/foggykitchen/terraform-oci-fk-adb)
- [terraform-oci-fk-pg](https://github.com/foggykitchen/terraform-oci-fk-pg)
- [terraform-oci-fk-basedb](https://github.com/foggykitchen/terraform-oci-fk-basedb)
- [terraform-oci-fk-bastion-service](https://github.com/foggykitchen/terraform-oci-fk-bastion-service)

---

## 📘 Getting Started

Start with:

- [docs/README.md](docs/README.md)
- [docs/architecture.md](docs/architecture.md)
- [docs/payload-contract.md](docs/payload-contract.md)
- [docs/module-map.md](docs/module-map.md)

Then choose one of the example payloads under `examples/`.

---

## 🛣️ Roadmap

- Add more payload variants under `examples/azure` and `examples/oci`
- Harden module source pinning to explicit tags
- Extend Azure private endpoint coverage beyond Storage
- Expand OCI examples with more service integrations
- Expand OCI DevOps patterns beyond build-only into deploy, trigger, canary, and blue-green flows

---

## Related technical articles

- [Azure Database Modules with Terraform: SQL, MySQL and PostgreSQL](https://foggykitchen.com/2026/09/07/azure-database-modules-terraform-sql-mysql-postgresql/)
  — Compare SQL, MySQL and PostgreSQL module composition and private connectivity options.
- [Private AKS Architecture with Terraform: ACR and Firewall](https://foggykitchen.com/2026/09/21/private-aks-architecture-terraform-acr-firewall/)
  — Follow the progression from private AKS and private ACR to centralized firewall egress.
- [Azure Data Pipelines with Terraform: From API and Blob Events to PostgreSQL](https://foggykitchen.com/2026/10/05/azure-data-pipelines-functions-event-hubs-postgresql/)
  — Trace API-driven and Blob-triggered ingestion through Functions and Event Hubs to PostgreSQL, including retry and idempotency boundaries.

## 🪪 License

Licensed under the **Universal Permissive License (UPL), Version 1.0**.  
See [LICENSE](LICENSE) for details.

---

© 2026 [FoggyKitchen.com](https://foggykitchen.com) - Cloud. Code. Clarity.
