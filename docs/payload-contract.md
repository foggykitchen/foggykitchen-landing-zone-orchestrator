# Payload Contract

This document explains the **payload design philosophy and contract shape** used by the orchestrator.

---

## 🎯 Purpose

The payload contract is **architecture-first**.

It should describe:

- what pattern the user wants
- where workloads should live
- which features are enabled
- what routing and security intent should apply

It should not try to become a raw dump of every low-level provider argument.

---

## 🧠 General Rules

1. Module sources are never configurable from YAML.
2. Payloads describe intent, not module implementation details.
3. Feature flags may enable or disable whole capabilities.
4. Workload placement uses stable logical references such as `subnet_ref`.
5. Payload readers should prefer logical names over cloud resource IDs where possible.

---

## 🔗 Reference Style

String references use dotted notation when a pattern needs to resolve a logical placement or dependency.

Examples:

- `hub.bastion`
- `app.frontend`
- `app.backend`
- `data.database`
- `data.private_endpoints`
- `spoke1.workload`
- `spoke2.workload`

These references are resolved in `locals.tf` into cloud-specific subnet IDs, CIDRs, or related resource targets.

---

## ☁️ Azure Payload Shape

Common Azure payload sections may include:

- `landing_zone`
- `cloud`
- `architecture`
- `features`
- `networking`
- `peering`
- `routing`
- `security`
- `nat_gateway`
- `bastion`
- `private_dns`
- `compute`
- `load_balancer`
- `storage`
- `functions`
- `devops`
- `frontdoor`
- `private_endpoints`
- `firewall`
- `data`

Not every Azure pattern uses all sections.

### Example Usage by Pattern

`hub_spoke` focuses on:

- `features`
- `networking`
- `peering`
- optional `routing`
- `security`
- `nat_gateway`
- `bastion`
- optional `private_dns`
- optional `compute`
- optional `load_balancer`

For NAT naming, the Azure hub-and-spoke pattern also accepts optional maps:

- `nat_gateway.names.<vnet_key>`
- `nat_gateway.public_ip_names.<vnet_key>`

When router-VM transit is used, the compute payload may also provide:

- `compute.instances.<name>.nic_nsg_name`

When `routing` is used for explicit transit, the Azure hub-and-spoke pattern also accepts:

- `routing.route_tables.<name>.subnet_refs`
- `routing.route_tables.<name>.routes[]`
- `routing.route_tables.<name>.routes[].next_hop_vm_ref`

Example:

```yaml
routing:
  enabled: true
  route_tables:
    rt-app-backend:
      subnet_refs:
        - app.backend
      routes:
        - name: to-data-via-router
          address_prefix: 10.30.0.0/16
          next_hop_type: VirtualAppliance
          next_hop_vm_ref: hubrouter
```

`private_endpoint` extends that with:

- `storage`
- `private_endpoints`
- optional `compute_storage_mounts`

For private DNS, a more explicit contract is:

- `private_dns.zones[].name`
- `private_dns.zones[].link_to_vnets`

Example:

```yaml
private_dns:
  enabled: true
  zones:
    - name: privatelink.file.core.windows.net
      link_to_vnets:
        - app
```

If the new per-zone structure is not used, the current Azure hub-and-spoke pattern falls back to the older shared-link behavior for backward compatibility.

For routed private endpoint consumption scenarios, the Azure private endpoint pattern also accepts:

- `compute_storage_mounts.enabled`
- `compute_storage_mounts.name`
- `compute_storage_mounts.subnet_ref`
- `compute_storage_mounts.mount_azure_files.enabled`
- `compute_storage_mounts.mount_azure_files.share_name`
- `compute_storage_mounts.mount_azure_files.mount_path`

Example:

```yaml
compute_storage_mounts:
  enabled: true
  name: vm-fk-app-pe-01
  subnet_ref: app.backend
  size: Standard_B2s
  private_ip_address_allocation: Static
  private_ip_address: 10.20.2.4
  mount_azure_files:
    enabled: true
    share_name: shared
    mount_path: /mnt/azurefiles
```

Why this sits outside generic `compute.instances`:

- the VM depends on Storage Account outputs
- cloud-init must be rendered after the Storage Account and file share exist
- this keeps the shared `hub_spoke` pattern storage-agnostic while still allowing a storage-aware consumer VM in the private endpoint pattern

Operational note for local applies:

- the example wrapper may also accept a `provisioner_public_ip` input
- this is not architecture intent and therefore does not live in YAML
- it exists only to allow the local OpenTofu runner to create Azure Files data-plane resources while the Storage Account remains locked down by network rules

### Azure Multiregion Compute Failover Summary

`multiregion_compute_failover` uses this top-level shape:

- `cloud`
- `architecture.network`
- `workload`
- `frontdoor`

It composes two regional VNet, NSG, NAT Gateway, Public IP, Load Balancer, and VM Scale Set stacks, plus one Azure Front Door Standard profile for priority-based origin failover.

Current contract keys:

- `cloud.subscription_id`
- `cloud.tenant_id`
- `cloud.primary_location`
- `cloud.standby_location`
- `cloud.resource_group.name`
- `architecture.network.primary_vnet.name`
- `architecture.network.primary_vnet.cidr`
- `architecture.network.primary_app_subnet.name`
- `architecture.network.primary_app_subnet.cidr`
- `architecture.network.primary_nat_gateway.name`
- `architecture.network.primary_nat_gateway.public_ip_name`
- `architecture.network.standby_vnet.name`
- `architecture.network.standby_vnet.cidr`
- `architecture.network.standby_app_subnet.name`
- `architecture.network.standby_app_subnet.cidr`
- `architecture.network.standby_nat_gateway.name`
- `architecture.network.standby_nat_gateway.public_ip_name`
- `workload.compute.admin_username`
- `workload.compute.ssh_public_key`
- `workload.compute.vm_size`
- `workload.compute.image_reference`
- `workload.compute.cloud_init_override.primary`
- `workload.compute.cloud_init_override.standby`
- `workload.load_balancer.primary_name`
- `workload.load_balancer.primary_public_ip_name`
- `workload.load_balancer.standby_name`
- `workload.load_balancer.standby_public_ip_name`
- `workload.load_balancer.sku`
- `workload.load_balancer.probe`
- `workload.load_balancer.rule`
- `workload.primary_site.name`
- `workload.primary_site.instance_count`
- `workload.primary_site.enable_autoscale`
- `workload.primary_site.autoscaling`
- `workload.standby_site.name`
- `workload.standby_site.instance_count`
- `workload.standby_site.enable_autoscale`
- `workload.standby_site.autoscaling`
- `frontdoor.name`
- `frontdoor.endpoint_name`
- `frontdoor.sku_name`
- `frontdoor.origin_group_name`
- `frontdoor.route_name`

The pattern intentionally has no payload key for cross-region private connectivity. The Azure basic failover path is Azure Front Door to two public regional Load Balancers, so VNet peering and VPN Gateway belong in a later enterprise/private-origin blueprint rather than this public parity pattern.

### Azure Database Private Access Summary

Azure database private-access patterns use the same top-level shape:

- `architecture.private_access.mode`
- `architecture.network`
- `workload.client`
- `data.<engine>`

| Pattern | Data block | Current mode values | Mode-specific network key | Azure target |
| --- | --- | --- | --- | --- |
| `postgresql_private_access` | `data.postgresql` | `delegated_subnet`, `private_endpoint` | `delegated_subnet` or `private_endpoint_subnet` | PostgreSQL delegated subnet or `postgresqlServer` Private Endpoint |
| `mysql_private_access` | `data.mysql` | `delegated_subnet`, `private_endpoint` | `delegated_subnet` or `private_endpoint_subnet` | MySQL delegated subnet or `mysqlServer` Private Endpoint |
| `sql_private_access` | `data.sql` | `private_endpoint` | `private_endpoint_subnet` | Azure SQL `sqlServer` Private Endpoint |
| `cosmosdb_private_access` | `data.cosmosdb` | `private_endpoint` | `private_endpoint_subnet` | Cosmos DB SQL API `Sql` Private Endpoint |

These payloads describe a self-contained single-region VNet with Azure Bastion, a private validation host, Private DNS, and no public database exposure.

### Azure Functions Event-Driven Data Pipeline Summary

`event_driven_data_pipeline` uses this top-level shape:

- `cloud.my_public_ip`
- `architecture.network`
- `functions`
- `data.storage`
- `data.postgresql`

It composes API Management, Azure Functions, Event Hubs, Function App host Storage, managed identity, RBAC, and PostgreSQL Flexible Server.

Current contract keys:

- `architecture.network.vnet.name`
- `architecture.network.vnet.cidr`
- `architecture.network.functions_subnet.name`
- `architecture.network.functions_subnet.cidr`
- `architecture.network.postgresql_subnet.name`
- `architecture.network.postgresql_subnet.cidr`
- `functions.source_path`
- `functions.identity.name`
- `functions.app.name`
- `functions.app.service_plan_name`
- `functions.app.sku`
- `functions.app.runtime_stack.language`
- `functions.app.runtime_stack.version`
- `functions.app.content_share_name`
- `functions.app.debug_mode`
- `functions.runtime.initiator_name`
- `functions.runtime.collector_name`
- `functions.runtime.validator_name`
- `functions.event_hub.namespace_name`
- `functions.event_hub.event_hub_name`
- `functions.api.name`
- `functions.api.api_name`
- `functions.api.display_name`
- `functions.api.path_prefix`
- `functions.api.route_name`
- `functions.api.route_path`
- `functions.api.validator_route_name`
- `functions.api.validator_route_path`
- `functions.api.publisher_name`
- `functions.api.publisher_email`
- `data.storage.account_name`
- `data.postgresql.private_dns_zone_name`
- `data.postgresql.server.name`
- `data.postgresql.server.version`
- `data.postgresql.server.sku`
- `data.postgresql.server.storage_mb`
- `data.postgresql.server.admin_login`
- `data.postgresql.server.admin_password`
- `data.postgresql.database.name`

The pattern packages the function sources from `functions.source_path` into one Azure Function App ZIP. The ZIP contains `fninitiator`, `fncollector`, and validation-only `fnvalidator`; APIM routes to `fninitiator` for ingestion and `fnvalidator` for example validation, while `fncollector` consumes Event Hubs through native Azure Functions trigger bindings. `cloud.my_public_ip` is used only to allow the local OpenTofu runner to reach the Function App host Storage Account during provisioning while keeping Storage network rules restricted.

### Azure Functions Bulk Ingestion Pipeline Summary

`bulk_ingestion_pipeline` uses this top-level shape:

- `cloud.my_public_ip`
- `architecture.network`
- `functions`
- `data.storage`
- `data.postgresql`

It composes Blob Storage, Event Grid, Azure Functions, Event Hubs, Function App host Storage, API Management for validation-only access, managed identity, RBAC, and PostgreSQL Flexible Server.

Current contract keys:

- `architecture.network.vnet.name`
- `architecture.network.vnet.cidr`
- `architecture.network.functions_subnet.name`
- `architecture.network.functions_subnet.cidr`
- `architecture.network.postgresql_subnet.name`
- `architecture.network.postgresql_subnet.cidr`
- `functions.source_path`
- `functions.identity.name`
- `functions.app.name`
- `functions.app.service_plan_name`
- `functions.app.sku`
- `functions.app.runtime_stack.language`
- `functions.app.runtime_stack.version`
- `functions.app.content_share_name`
- `functions.app.debug_mode`
- `functions.runtime.bulkload_name`
- `functions.runtime.collector_name`
- `functions.runtime.validator_name`
- `functions.event_hub.namespace_name`
- `functions.event_hub.event_hub_name`
- `functions.event_grid.system_topic_name`
- `functions.event_grid.event_subscription_name`
- `functions.api.name`
- `functions.api.api_name`
- `functions.api.display_name`
- `functions.api.path_prefix`
- `functions.api.validator_route_name`
- `functions.api.validator_route_path`
- `functions.api.publisher_name`
- `functions.api.publisher_email`
- `data.storage.account_name`
- `data.storage.container_name`
- `data.postgresql.private_dns_zone_name`
- `data.postgresql.server.name`
- `data.postgresql.server.version`
- `data.postgresql.server.sku`
- `data.postgresql.server.storage_mb`
- `data.postgresql.server.admin_login`
- `data.postgresql.server.admin_password`
- `data.postgresql.database.name`

The pattern packages the function sources from `functions.source_path` into one Azure Function App ZIP. The ZIP contains `fnbulkload`, `fncollector`, and validation-only `fnvalidator`; Event Grid routes Blob Created events only to `fnbulkload`, APIM exposes only `fnvalidator` for example validation, and `fncollector` consumes Event Hubs through native Azure Functions trigger bindings. `cloud.my_public_ip` is used only to allow the local OpenTofu runner to reach the Function App host Storage Account and ingestion container during provisioning or manual validation while keeping Storage network rules restricted.

`firewall_transit` focuses on:

- `networking`
- `peering`
- `firewall`
- `routing`
- `compute`

`aks_basic` focuses on:

- `architecture.network`
- `workload.jump`
- `data.aks`

For AKS basic private access, the current contract is:

- `architecture.network.vnet.name`
- `architecture.network.vnet.cidr`
- `architecture.network.node_subnet.name`
- `architecture.network.node_subnet.cidr`
- `architecture.network.jump_subnet.name`
- `architecture.network.jump_subnet.cidr`
- `architecture.network.bastion_subnet.cidr`
- optional `architecture.network.nat_gateway.name`
- optional `architecture.network.nat_gateway.public_ip_name`
- optional `architecture.network.route_table.name`
- `workload.jump.name`
- `workload.jump.shape`
- `workload.jump.admin_username`
- `workload.jump.ssh_authorized_keys`
- `data.aks.cluster.name`
- `data.aks.cluster.kubernetes_version`
- `data.aks.cluster.network_plugin`
- `data.aks.cluster.service_cidr`
- `data.aks.cluster.dns_service_ip`
- `data.aks.cluster.private_cluster_enabled`
- `data.aks.cluster.outbound_type`
- `data.aks.default_node_pool.node_count`
- `data.aks.default_node_pool.vm_size`

Example:

```yaml
architecture:
  network:
    vnet:
      name: vnet-fk-azure-aks-basic-dev
      cidr: 10.180.0.0/16
    node_subnet:
      name: snet-fk-aks-nodes
      cidr: 10.180.10.0/24
    jump_subnet:
      name: snet-fk-aks-jump
      cidr: 10.180.20.0/24
    bastion_subnet:
      cidr: 10.180.30.0/26

workload:
  jump:
    name: vm-fk-aks-jump
    shape: Standard_B1s
    admin_username: azureuser
    ssh_authorized_keys:
      - ssh-rsa REPLACE_WITH_PUBLIC_KEY_ONLY

data:
  aks:
    cluster:
      name: aks-fk-basic-dev
      kubernetes_version: "1.34"
      network_plugin: azure
      service_cidr: 10.200.0.0/16
      dns_service_ip: 10.200.0.10
      private_cluster_enabled: true
      outbound_type: userDefinedRouting
    default_node_pool:
      node_count: 1
      vm_size: Standard_D2s_v3
```

The AKS basic pattern supports only a private cluster with Azure CNI and `outbound_type = "userDefinedRouting"`. The node subnet receives an associated empty route table, and NAT Gateway provides outbound egress for private nodes. `data.aks.acr` is handled by `aks_private_acr`; `data.aks.cmk`, `data.aks.diagnostics`, and `data.aks.additional_node_pools` are reserved for richer blueprint-tier AKS patterns.

`aks_private_acr` extends the `aks_basic` payload with:

- `architecture.network.private_endpoint_subnet.name`
- `architecture.network.private_endpoint_subnet.cidr`
- `data.aks.acr.name`
- `data.aks.acr.sku`
- `data.aks.acr.admin_enabled`
- `data.aks.acr.public_network_access_enabled`
- optional `data.aks.acr.private_dns_zone_name`
- optional `data.aks.acr.private_endpoint_name`

Example extension:

```yaml
architecture:
  network:
    private_endpoint_subnet:
      name: snet-fk-acr-private-endpoint
      cidr: 10.181.40.0/24

data:
  aks:
    acr:
      name: fkaksacrdev001
      sku: Premium
      admin_enabled: false
      public_network_access_enabled: false
      private_dns_zone_name: privatelink.azurecr.io
      private_endpoint_name: pe-fk-aks-acr-dev
```

The `aks_private_acr` pattern requires ACR Premium for Private Endpoint support, uses ACR Private Endpoint subresource `registry`, creates or links `privatelink.azurecr.io`, disables public registry access, and assigns `AcrPull` to the AKS kubelet identity after AKS and ACR exist.

### Azure DevOps Build and Deploy AKS

`devops_build_and_deploy_aks` consumes the private AKS/ACR infrastructure blocks above and adds the following CI/CD contract. It is a separate flat composition; the baseline AKS patterns are unchanged.

| Key | Required / default | Meaning |
| --- | --- | --- |
| `cloud.subscription_id` | required | Subscription for the ARM OIDC endpoint; match provider configuration |
| `cloud.tenant_id` | provided by example | Tenant metadata; configure the AzureRM/AzureAD providers consistently |
| `cloud.subscription_name` | required | Subscription display name for the ARM endpoint |
| `devops.organization_url` | required | `https://dev.azure.com/ORGANIZATION`; same organization as the provider |
| `devops.project.name` | required | New private DevOps project |
| `devops.github.repository` | `foggykitchen/foggykitchen-hello-world` | GitHub owner/repo with existing pipeline YAML |
| `devops.github.branch` | `master` | Source branch containing the YAML; select the companion feature branch until merged |
| `devops.build.agent_pool_name` | required | New pool created for the jump VM's self-hosted Build agent |
| `devops.pipeline.name` | `fk-build-and-deploy-aks` | YAML pipeline definition name |

CI/CD extension example (combine with the full network/AKS payload in the [runnable example](../examples/azure/devops/build_and_deploy_aks/basic/landing-zone.yaml)):

```yaml
cloud:
  subscription_id: "YOUR_SUBSCRIPTION_ID"
  tenant_id: "YOUR_TENANT_ID"
  subscription_name: "Subscription 1"

devops:
  organization_url: https://dev.azure.com/foggykitchendevops
  project:
    name: fk-devops-aks-dev
  github:
    repository: foggykitchen/foggykitchen-hello-world
    branch: feat/azure-devops-private-aks
  build:
    agent_pool_name: fk-private-acr-build
  pipeline:
    name: fk-build-and-deploy-aks

workload:
  jump:
    name: vm-fk-aks-devops-jump
    shape: Standard_B2s
    admin_username: azureuser
    ssh_authorized_keys: [] # Wrapper supplies admin_ssh_public_key separately.
```

`payload_file` and `payload_template_vars` remain the pattern entry points. An optional sensitive module input `admin_ssh_public_key` overrides `workload.jump.ssh_authorized_keys`; if null, exactly one key must be supplied in YAML. The basic wrapper accepts an empty public key and generates RSA-4096 using TLS. It passes the generated public key separately, keeping the decoded payload and subnet keys known during plan. The private-key output is sensitive.

Guardrails require private AKS, Azure CNI, `userDefinedRouting`, Premium ACR with public access disabled, and exactly one jump key. `workload.jump.cloud_init_override` is rejected because this pattern owns the Build agent bootstrap. Pool/VM/organization names are validated before interpolation in the registration helper. CMK, diagnostics and additional node pools are rejected.

Provider credentials and registration tokens are not payload fields. The example's DevOps provider uses Azure CLI authentication; the GitHub source endpoint uses `AZDO_GITHUB_SERVICE_CONNECTION_PAT`. Cloud-init installs the agent but does not register it with a stored PAT. Use the installed helper after apply, then run the pipeline once the agent is Online. The YAML path is fixed as `azure-pipelines-cicd-aks.yml`, with `fk-azure-oidc` and `fk-configuration` matching the companion file. Azure deploy logic belongs in that YAML, not in new Terraform stage-type inputs.

`postgresql_private_access` focuses on:

- `architecture.private_access`
- `architecture.network`
- `workload.client`
- `data.postgresql`

For PostgreSQL private access, the shared contract is:

- `architecture.private_access.mode`
- `architecture.network.vnet.name`
- `architecture.network.vnet.cidr`
- `architecture.network.client_subnet.name`
- `architecture.network.client_subnet.cidr`
- `architecture.network.bastion_subnet.cidr`
- `workload.client.name`
- `workload.client.shape`
- `workload.client.admin_username`
- `workload.client.ssh_authorized_keys`
- `data.postgresql.server.name`
- `data.postgresql.server.private_dns_zone_name`
- `data.postgresql.server.version`
- `data.postgresql.server.sku`
- `data.postgresql.server.storage_mb`
- `data.postgresql.server.admin_login`
- `data.postgresql.server.admin_password`
- `data.postgresql.database.name`

For `architecture.private_access.mode = delegated_subnet`, the pattern also consumes:

- `architecture.network.delegated_subnet.name`
- `architecture.network.delegated_subnet.cidr`

Delegated-subnet example:

```yaml
architecture:
  private_access:
    mode: delegated_subnet
  network:
    vnet:
      name: vnet-fk-azure-pg-private-access-dev
      cidr: 10.130.0.0/16
    client_subnet:
      name: snet-fk-pg-client
      cidr: 10.130.10.0/24
    bastion_subnet:
      cidr: 10.130.30.0/26
    delegated_subnet:
      name: snet-fk-pg-flexible
      cidr: 10.130.20.0/24

workload:
  client:
    name: vm-fk-pg-client
    shape: Standard_B1s
    admin_username: azureuser
    ssh_authorized_keys:
      - ssh-rsa REPLACE_WITH_PUBLIC_KEY_ONLY

data:
  postgresql:
    server:
      name: fk-pg-private-dev
      private_dns_zone_name: fk-azure-pg-private-access-dev.postgres.database.azure.com
      version: "16"
      sku: GP_Standard_D2s_v3
      storage_mb: 32768
      admin_login: pgadmin
      admin_password: REPLACE_WITH_STRONG_PASSWORD
    database:
      name: foggydb
```

For `architecture.private_access.mode = private_endpoint`, the pattern also consumes:

- `architecture.network.private_endpoint_subnet.name`
- `architecture.network.private_endpoint_subnet.cidr`

Private Endpoint example:

```yaml
architecture:
  private_access:
    mode: private_endpoint
  network:
    vnet:
      name: vnet-fk-azure-pg-pe-private-access-dev
      cidr: 10.170.0.0/16
    client_subnet:
      name: snet-fk-pg-pe-client
      cidr: 10.170.10.0/24
    private_endpoint_subnet:
      name: snet-fk-pg-private-endpoint
      cidr: 10.170.20.0/24
    bastion_subnet:
      cidr: 10.170.30.0/26

workload:
  client:
    name: vm-fk-pg-pe-client
    shape: Standard_B1s
    admin_username: azureuser
    ssh_authorized_keys:
      - ssh-rsa REPLACE_WITH_PUBLIC_KEY_ONLY

data:
  postgresql:
    server:
      name: fk-pg-pe-private-dev
      private_dns_zone_name: privatelink.postgres.database.azure.com
      version: "16"
      sku: GP_Standard_D2s_v3
      storage_mb: 32768
      admin_login: pgadmin
      admin_password: REPLACE_WITH_STRONG_PASSWORD
    database:
      name: foggydb
```

The PostgreSQL Private Endpoint subresource is `postgresqlServer` and the Private DNS Zone is `privatelink.postgres.database.azure.com`. `data.postgresql.entra`, `data.postgresql.cmk`, and `data.postgresql.diagnostics` are reserved for a later secure variant.

`sql_private_access` focuses on:

- `architecture.private_access`
- `architecture.network`
- `workload.client`
- `data.sql`

For Azure SQL Private Endpoint access, the current contract is:

- `architecture.private_access.mode`
- `architecture.network.vnet.name`
- `architecture.network.vnet.cidr`
- `architecture.network.client_subnet.name`
- `architecture.network.client_subnet.cidr`
- `architecture.network.bastion_subnet.cidr`
- `architecture.network.private_endpoint_subnet.name`
- `architecture.network.private_endpoint_subnet.cidr`
- `workload.client.name`
- `workload.client.shape`
- `workload.client.admin_username`
- `workload.client.ssh_authorized_keys`
- `data.sql.server.name`
- `data.sql.server.private_dns_zone_name`
- `data.sql.server.version`
- `data.sql.server.admin_login`
- `data.sql.server.admin_password`
- `data.sql.database.name`
- `data.sql.database.sku_name`
- `data.sql.database.max_size_gb`

Example:

```yaml
architecture:
  private_access:
    mode: private_endpoint
  network:
    vnet:
      name: vnet-fk-azure-sql-private-access-dev
      cidr: 10.140.0.0/16
    client_subnet:
      name: snet-fk-sql-client
      cidr: 10.140.10.0/24
    private_endpoint_subnet:
      name: snet-fk-sql-private-endpoint
      cidr: 10.140.20.0/24
    bastion_subnet:
      cidr: 10.140.30.0/26

workload:
  client:
    name: vm-fk-sql-client
    shape: Standard_B1s
    admin_username: azureuser
    ssh_authorized_keys:
      - ssh-rsa REPLACE_WITH_PUBLIC_KEY_ONLY

data:
  sql:
    server:
      name: fk-sql-private-dev
      private_dns_zone_name: privatelink.database.windows.net
      version: "12.0"
      admin_login: sqladmin
      admin_password: REPLACE_WITH_STRONG_PASSWORD
    database:
      name: foggydb
      sku_name: S0
      max_size_gb: 2
```

The Azure SQL pattern supports only Private Endpoint mode. `data.sql.entra`, `data.sql.cmk`, and `data.sql.diagnostics` are reserved for a later secure variant.

`mysql_private_access` focuses on:

- `architecture.private_access`
- `architecture.network`
- `workload.client`
- `data.mysql`

For MySQL private access, the current contract is:

- `architecture.private_access.mode`
- `architecture.network.vnet.name`
- `architecture.network.vnet.cidr`
- `architecture.network.client_subnet.name`
- `architecture.network.client_subnet.cidr`
- `architecture.network.bastion_subnet.cidr`
- `architecture.network.delegated_subnet.name` when `mode = delegated_subnet`
- `architecture.network.delegated_subnet.cidr` when `mode = delegated_subnet`
- `architecture.network.private_endpoint_subnet.name` when `mode = private_endpoint`
- `architecture.network.private_endpoint_subnet.cidr` when `mode = private_endpoint`
- `workload.client.name`
- `workload.client.shape`
- `workload.client.admin_username`
- `workload.client.ssh_authorized_keys`
- `data.mysql.server.name`
- `data.mysql.server.private_dns_zone_name`
- `data.mysql.server.version`
- `data.mysql.server.sku`
- `data.mysql.server.storage`
- `data.mysql.server.storage.size_gb`
- `data.mysql.server.admin_login`
- `data.mysql.server.admin_password`
- `data.mysql.database.name`
- optional `data.mysql.database.charset`
- optional `data.mysql.database.collation`

Example:

```yaml
architecture:
  private_access:
    mode: delegated_subnet
  network:
    vnet:
      name: vnet-fk-azure-mysql-private-access-dev
      cidr: 10.150.0.0/16
    client_subnet:
      name: snet-fk-mysql-client
      cidr: 10.150.10.0/24
    bastion_subnet:
      cidr: 10.150.30.0/26
    delegated_subnet:
      name: snet-fk-mysql-flexible
      cidr: 10.150.20.0/24

workload:
  client:
    name: vm-fk-mysql-client
    shape: Standard_B1s
    admin_username: azureuser
    ssh_authorized_keys:
      - ssh-rsa REPLACE_WITH_PUBLIC_KEY_ONLY

data:
  mysql:
    server:
      name: fk-mysql-private-dev
      private_dns_zone_name: fk-azure-mysql-private-access-dev.mysql.database.azure.com
      version: "8.0.21"
      sku: GP_Standard_D2ds_v4
      storage:
        size_gb: 32
      admin_login: mysqladmin
      admin_password: REPLACE_WITH_STRONG_PASSWORD
    database:
      name: foggydb
```

The MySQL pattern supports Azure Database for MySQL Flexible Server with delegated-subnet or Private Endpoint private access. For delegated-subnet mode, the Private DNS Zone must end with `mysql.database.azure.com`. For Private Endpoint mode, the Private Endpoint subresource is `mysqlServer` and the Private DNS Zone is `privatelink.mysql.database.azure.com`. `data.mysql.entra`, `data.mysql.cmk`, and `data.mysql.diagnostics` are reserved for a later secure variant.

---

`cosmosdb_private_access` focuses on:

- `architecture.private_access`
- `architecture.network`
- `workload.client`
- `data.cosmosdb`

For Cosmos DB SQL API Private Endpoint access, the current contract is:

- `architecture.private_access.mode`
- `architecture.network.vnet.name`
- `architecture.network.vnet.cidr`
- `architecture.network.client_subnet.name`
- `architecture.network.client_subnet.cidr`
- `architecture.network.bastion_subnet.cidr`
- `architecture.network.private_endpoint_subnet.name`
- `architecture.network.private_endpoint_subnet.cidr`
- `workload.client.name`
- `workload.client.shape`
- `workload.client.admin_username`
- `workload.client.ssh_authorized_keys`
- `data.cosmosdb.account.name`
- `data.cosmosdb.account.private_dns_zone_name`
- `data.cosmosdb.account.kind`
- `data.cosmosdb.sql_database.name`
- optional `data.cosmosdb.sql_database.throughput`
- `data.cosmosdb.sql_container.name`
- `data.cosmosdb.sql_container.partition_key_paths`
- optional `data.cosmosdb.sql_container.partition_key_version`

Example:

```yaml
architecture:
  private_access:
    mode: private_endpoint
  network:
    vnet:
      name: vnet-fk-azure-cosmosdb-private-access-dev
      cidr: 10.160.0.0/16
    client_subnet:
      name: snet-fk-cosmosdb-client
      cidr: 10.160.10.0/24
    private_endpoint_subnet:
      name: snet-fk-cosmosdb-private-endpoint
      cidr: 10.160.20.0/24
    bastion_subnet:
      cidr: 10.160.30.0/26

workload:
  client:
    name: vm-fk-cosmosdb-client
    shape: Standard_B1s
    admin_username: azureuser
    ssh_authorized_keys:
      - ssh-rsa REPLACE_WITH_PUBLIC_KEY_ONLY

data:
  cosmosdb:
    account:
      name: fk-cosmosdb-private-dev
      private_dns_zone_name: privatelink.documents.azure.com
      kind: GlobalDocumentDB
    sql_database:
      name: foggydb
      throughput: 400
    sql_container:
      name: items
      partition_key_paths:
        - /partitionKey
      partition_key_version: 2
```

The Cosmos DB pattern supports only the SQL API with Private Endpoint access. The Private Endpoint subresource is `Sql` and the Private DNS Zone is `privatelink.documents.azure.com`. Cosmos DB has no Entra administrator concept; a later secure variant should use `local_authentication_enabled = false` with data-plane RBAC role assignments and `key_vault_key_id` / `default_identity_type` for customer-managed keys. `data.cosmosdb.identity`, `data.cosmosdb.cmk`, `data.cosmosdb.diagnostics`, and `data.cosmosdb.rbac` are reserved for a later secure variant.

---

## ☁️ OCI Payload Shape

Common OCI payload sections may include:

- `landing_zone`
- `cloud`
- `architecture`
- `networking`
- `connectivity`
- `compute`
- `load_balancer`

### Example Usage by Pattern

`drg_cross_region` focuses on:

- split-region `networking`
- `connectivity.drg`
- explicit home and peer route table intent

`lpg_local_peering` focuses on:

- multi-VCN `networking`
- `connectivity.lpg`
- private `compute`
- private `load_balancer`

---

### OCI PostgreSQL Private Access

[Pattern](../patterns/oci/postgresql_private_access/) · [Single node](../examples/oci/database/postgresql/private_access/basic/landing-zone.yaml) · [Same-region HA](../examples/oci/database/postgresql/high_availability/same_region/basic/landing-zone.yaml)

Set cloud.tenancy_ocid, cloud.compartment_ocid and cloud.workload_region. Supply a private IPv4 /16 in architecture.network.vcn_cidr. Subnet numbers 1, 2 and 3 are client, DB and Bastion /24s respectively. Keep IPv6 off. Set access.bastion.client_cidr_allow_list to nonempty IPv4 CIDRs excluding /0. Session TTL is 1800–10800 seconds. The only workload.client.ssh_authorized_keys entry must be `${admin_ssh_public_key}`, resolved after template rendering.

| data.postgresql field | Contract |
| --- | --- |
| display_name, db_version | Required name and major 14–17. Changing major replaces the system. |
| admin_credentials | username, password_secret_id and password_secret_version (positive decimal string) are required. No password value. |
| instance_count, reader_endpoint_enabled | Creation count 1–8 including writer, default 1. Reader defaults off. Enable for HA. A one-node reader routes to the writer. |
| shape, instance_ocpu_count, instance_memory_size_in_gbs | pg defaults to E5 Flex, 1 OCPU and 16 GB per node. Module sizing validations apply. |
| storage | Defaults to regional. Set availability_domain exactly when is_regionally_durable is false. Optional iops. |
| configuration | Optional overrides map and/or admin_enabled_extensions list such as `[vector]`. |
| backup_policy | Defaults to DAILY at 02:00 UTC with retention_days 7. See [pg inputs](https://github.com/foggykitchen/terraform-oci-fk-pg/blob/v0.2.0/inputs.tf#L156-L211) for schedule options. |
| pitr_policy, maintenance_window_start | PITR defaults to enabled with restore_days 7. Optional maintenance start such as SUN 03:00 UTC (supply `SUN 03:00`). |

The pattern excludes fixed endpoint IPs, per-node details and cross-system replication. The postgresql_private_access output provides endpoints, public CA, password-free connection hint, node IDs and role, count, DB system ID and Managed SSH access metadata.

### OCI BaseDB Private Access

`patterns/oci/basedb_private_access` consumes the following contract. All paths below are relative to the YAML root; fields with defaults may be omitted. The wrapper uses a required existing compartment and workload-region provider. Database version has **no default**. Payload compatibility metadata describes the v2.3.1 release and is informational.

| Key | Type | Required / default |
| --- | --- | --- |
| `landing_zone.name` | string | `fk-oci-basedb-private-access-dev` |
| `landing_zone.defined_tags`, `landing_zone.freeform_tags` | map(string) | `{}` each |
| `cloud.tenancy_ocid`, `cloud.compartment_ocid`, `cloud.workload_region` | string | Required; existing tenancy/compartment and subscribed region |
| `architecture.network.vcn_cidr` | string (IPv4 CIDR) | `10.130.0.0/16` |
| `architecture.network.client_subnet_cidr` | string (IPv4 CIDR) | `10.130.10.0/24` |
| `architecture.network.db_subnet_cidr` | string (IPv4 CIDR) | `10.130.20.0/24` |
| `access.bastion.name` | string | `fkbasedbbastionservice` |
| `access.bastion.client_cidr_allow_list` | list(string), IPv4 CIDRs | Required, nonempty; no /0. Example injects `${operator_client_cidr}` from runtime variable |
| `access.bastion.session_ttl_in_seconds` | number | `3600`; 1800–10800 |
| `access.bastion.create_session` | bool | `true`; false creates no managed SSH session |
| `workload.client.name` | string | `<landing_zone.name>-client` |
| `workload.client.shape` | string | `VM.Standard.E5.Flex` |
| `workload.client.operating_system` | string | `Oracle Linux` |
| `workload.client.operating_system_version` | string | `9` |
| `workload.client.shape_config` | object({ocpus=number, memory_in_gbs=number}) | `{ocpus=1, memory_in_gbs=8}` |
| `workload.client.ssh_authorized_keys` | list(string) | Required, exactly one shared key; example uses `${admin_ssh_public_key}` runtime placeholder |
| `workload.client.cloud_init_override` | string or null | `null`; replaces the full default cloud-init installing nmap-ncat/bind-utils and instructions |
| `data.basedb.display_name`, `data.basedb.hostname` | string | Required |
| `data.basedb.shape` | string | `VM.BaseDB.x86` |
| `data.basedb.compute_model` | string | `ECPU` |
| `data.basedb.compute_count` | number | `4`; upstream ECPU validation requires multiples of 4, at least 4 |
| `data.basedb.data_storage_size_in_gb` | number | `256` |
| `data.basedb.database_name` | string | Required; upstream limit: starts with a letter, max 8 alphanumeric characters |
| `data.basedb.pdb_name` | string | Required; example `FKPDB1` |
| `data.basedb.database_version` | string | **Required**; `${database_version}`, e.g. `23.26.4.0.0` only after regional verification |
| `data.basedb.database_edition` | string | `STANDARD_EDITION` |
| `data.basedb.license_model` | string | `LICENSE_INCLUDED` |
| `data.basedb.auto_backup_enabled` | bool | `false` |
| `data.basedb.availability_domain` | string or null | First AD returned in workload region |
| `data.basedb.fault_domains` | list(string) or null | `null` |
| `data.basedb.encryption` | object or null | Optional; omitted/null keeps Oracle-managed encryption |
| `data.basedb.encryption.vault_id` | string or null | `null`; existing Vault OCID, required together with `kms_key_id` |
| `data.basedb.encryption.kms_key_id` | string or null | `null`; existing AES-256 key OCID, required together with `vault_id` |
| `data.basedb.encryption.kms_key_version_id` | string or null | `null`; optional CDB key version, requires the key/Vault pair |
| `data.basedb.admin_password` | runtime placeholder | Required literal `${basedb_admin_password}` in template; never a committed password |
| `compatibility.orchestrator` | string | Example metadata `v2.3.1` |
| `compatibility.opentofu`, `compatibility.oci_provider` | string | Example metadata `>= 1.11.0` and `>= 9.12.1, < 10.0.0` |
| `compatibility.modules` | map(string) | basedb v0.2.1, bastion-service v0.2.0, compute v0.3.0, nsg v0.2.0, vcn v0.3.0 |

Pattern inputs are `payload_file`, `payload_template_vars` (map(string), default `{}`, non-secret and known during plan), `basedb_admin_password` (required sensitive string, 12–30 characters), and `admin_ssh_public_key` (required string, may be generated during apply). The YAML renderer substitutes sentinel values for the two runtime placeholders; module inputs receive the actual password and key separately. This avoids propagating a password or unknown generated key into topology/for_each expressions. The wrapper's empty SSH-key default generates one RSA-4096 key, whose private output is sensitive. The SYS password and operator CIDR are supplied through `TF_VAR_*`, never through committed YAML/tfvars values.

`role = PRIMARY`, one DB node, no public IPs, no IGW, subnet ingress prohibitions, NSGs and a 600-second Bastion readiness allowance are fixed pattern decisions. The DB security list is empty; the client security list has only endpoint egress TCP/22 to the client subnet and TCP/1521 to the DB subnet because the Bastion private endpoint cannot use the client VM NSG. The client and BaseDB share the one SSH key. Both BaseDB providers map to the workload provider (`oci.target = oci`). ECPU selects LVM internally in module v0.2.1; no `storage_management` input exists. `create_session = false` yields null session outputs; port forwarding to DB/1521 is an explicit OCI CLI step, not a second Terraform session. The baseline is ECPU; legacy OCPU and Data Guard require separately reviewed patterns rather than changing these fields in isolation.

CMK is a creation-time option: adding or changing any encryption field can replace the DB system. Existing PRIMARY deployments should leave encryption omitted and review a plan before apply; no new PRIMARY resources are expected from the module upgrade alone. External DB-node dynamic-group/key IAM must already be effective or creation fails; see the [pattern IAM prerequisites](../patterns/oci/basedb_private_access/README.md#external-iam-prerequisites). The pattern creates no Vault/key/IAM resources and reads no secrets. It does not enable STANDBY cleanup or Data Guard.

The additive PDB metadata fields use one read-only data source and have not been exercised live. `pdb_service` is the final slash-delimited segment of the first PDB default string (OCI list order), or null when unavailable; `pdb_connection_strings` preserves each PDB name and connection list, with an empty map when no PDBs are returned. Existing output keys remain unchanged.

Outputs: `basedb_private_access` (IDs, private IPs, password-free CDB connection strings, `pdb_connection_strings` map and `pdb_service`, subnet/NSG IDs), `bastion` (bastion ID, optional session ID/SSH command), `validation_host` (instance ID/private IP/nc command), `network` (VCN/subnet IDs and CIDRs). The wrapper additionally exports the sensitive generated SSH private key. See the [basic example](../examples/oci/database/basedb/private_access/basic/README.md) for costs, operator instructions and validation limits.

---

### OCI BaseDB Data Guard Same Region

`patterns/oci/basedb_data_guard_same_region` is a new v2.4.0 contract. It uses the same four runtime inputs and secret/template boundary as BaseDB private access above. Cloud identity, existing compartment, explicit `database_version`, password placeholder, one SSH key, Bastion allow-list/TTL and client shape/cloud-init fields retain those types and requirements. Network CIDRs must be nonoverlapping IPv4 subnets contained in the VCN.

| Key | Type | Required / default |
| --- | --- | --- |
| `landing_zone.name` | string | `fk-oci-basedb-dg-same-region-dev` |
| `architecture.network.vcn_cidr` | IPv4 CIDR string | `10.30.0.0/16` |
| `architecture.network.client_subnet_cidr`, `db_subnet_cidr` | IPv4 CIDR string | `10.30.0.0/24`, `10.30.1.0/24` |
| `data.basedb.primary_display_name`, `standby_display_name` | string | `<landing_zone.name>-primary`, `<landing_zone.name>-standby` |
| `data.basedb.primary_hostname`, `standby_hostname` | string | `fkprimary`, `fkstandby` |
| `data.basedb.primary_ad` | string or null | Frankfurt AD-3 when available, otherwise first regional AD; explicit value must belong to region |
| `data.basedb.standby_ad` | string or null | Next AD after primary, wrapping to first; same AD in a one-AD region |
| `data.basedb.primary_fault_domain`, `standby_fault_domain` | string or null | `FAULT-DOMAIN-1`, `FAULT-DOMAIN-2`; valid labels 1–3; same AD+FD rejected |
| `data.basedb.database_edition` | string | `ENTERPRISE_EDITION`; Standard rejected; EE HIGH/EXTREME PERFORMANCE also accepted |
| `data.basedb.shape`, `compute_model`, `compute_count` | string, string, number | `VM.BaseDB.x86`, `ECPU`, `4` per system |
| `data.basedb.data_storage_size_in_gb` | number | `256` per system |
| `data.basedb.database_name`, `pdb_name`, `database_version` | string | Required; version verified by operator in target region |
| `data.basedb.license_model`, `auto_backup_enabled` | string, bool | `LICENSE_INCLUDED`, `false` |
| `data.basedb.encryption` | object or null | Omitted/null: Oracle-managed; PRIMARY-only, existing key, not live-tested with DG |
| `data.basedb.encryption.vault_id`, `kms_key_id` | string or null | Both null or both nonempty; existing Vault/AES-256 key |
| `data.basedb.encryption.kms_key_version_id` | string or null | `null`; nonempty version requires the pair |
| `data.data_guard.protection_mode` | string | `MAXIMUM_PERFORMANCE` only |
| `data.data_guard.transport_type` | string | `ASYNC` only |
| `data.data_guard.active_data_guard` | bool | `false` only |
| `data.data_guard.standby_cleanup.enabled` | bool | `false` |
| `data.data_guard.standby_cleanup.oci_cli_profile` | string or null | `null`; supplied profile must be nonblank |
| `compatibility.orchestrator` | string | Example `v2.4.0` |
| `compatibility.modules` | map(string) | basedb v0.2.1, vcn v0.3.0, nsg v0.2.0, compute v0.3.0, bastion-service v0.2.0 |

Bastion name defaults to `fkbasedbdgbastion`; the example explicitly uses `fkbasedbdgbastion`. The fixed VCN/subnet DNS labels generate `primary.fqdn`. Bastion targets the client only. The six stateful DB NSG rules allow TCP/22 and TCP/1521 from the client subnet, TCP/1521 ingress and egress within the DB subnet, outbound TCP/443 to 0.0.0.0/0, and inbound ICMP type 3/code 4 from 0.0.0.0/0 for path MTU discovery. The private routes send regional OCI services through the Service Gateway and other HTTPS traffic through NAT. The standby inherits database edition/version/key/SSH configuration; no CMK arguments are passed to STANDBY. Do not copy single-primary `availability_domain`, `fault_domains`, `display_name` or `hostname` keys into this contract; use the primary/standby keys above.

CMK requires external IAM for both node identities, and adding/changing encryption forces replacement. No Vault/key/IAM resources or secret reads are created. Oracle supports DG with OCI Vault, but Vault reachability and CMK+DG are **UNVERIFIED** for this composition. Keep encryption omitted until separately reviewed. See the [example IAM prerequisites](../examples/oci/database/basedb/data_guard/same_region/basic/README.md#optional-cmk--not-live-tested-with-data-guard).

Cleanup uses the blueprint object shape; region is derived from nonempty `cloud.workload_region`. Enabling requires Bash, OCI CLI, authenticated default credentials or the named profile, database delete/read permissions, and a prior approved apply to record the setting. Static guards check region/profile, not installed tools or credentials. Historical upstream example 02 terminated in one destroy without the hook, so default remains off. The [Frankfurt deployment](../examples/oci/database/basedb/data_guard/same_region/basic/README.md#cleanup) also terminated both systems with the hook disabled.

Output objects have exact keys:

- `primary`: `db_system_id`, `database_id`, `private_ips`, `fqdn`, `connection_strings`, `pdb_connection_strings`, `pdb_service`.
- `standby`: `db_system_id`, `database_id`, `private_ips`, `connection_strings`, `pdb_connection_strings`, `data_guard_role`, `db_system_id_for_cleanup`, `region`, `cleanup_enabled`. No `pdb_service`: standby is MOUNTED.
- `data_guard`: `association_id`, `peer_association_id`, `protection_mode`, `transport_type`.
- `bastion`, `client_host`, `network`, `validation`: access IDs/commands, private host, network IDs/CIDRs and password-free verification hints; wrapper additionally exports sensitive generated SSH private key.

PDB service extraction uses `try(regex("[^/]+$", ...), null)` on the first default connection string, with null for missing/empty strings. PDB maps remain informational on standby. Verification hints are not live evidence. Full example: [same-region/basic](../examples/oci/database/basedb/data_guard/same_region/basic/README.md).

---

## 🔒 Public Contract Boundary

This public repository documents the payload contract for the currently exposed Azure and OCI reference patterns.

More advanced multicloud payload contracts may be maintained separately in the private:

- `foggykitchen-landing-zone-blueprint`

repository when they are treated as premium blueprint content.

---

## ⚠️ Contract Philosophy

The payload contract should evolve carefully.

Good evolution:

- add a new section for a clearly separate capability
- add a new logical reference type
- add a new pattern-specific subtree

Bad evolution:

- exposing raw module source strings
- turning payloads into unstructured provider argument bags
- forcing unrelated patterns into a single schema for the sake of uniformity

## Azure DevOps build and deploy to Container Apps

The payload defines `landing_zone.name` and `default_tags` (including `environment`), `cloud.{subscription_id,subscription_name,tenant_id,location,resource_group.name}`, `architecture.acr.name_prefix`, `architecture.log_analytics.name`, `devops.{organization_url,project.name,github.repository,github.branch,pipeline.name,pipeline.yaml_path}` and `container_apps.{name,environment_name,pull_identity_name}`. Organization/subscription inputs also configure the providers. The app repo supplies the YAML. GitHub credentials stay outside the payload. The separate state bootstrap uses the active subscription and supplies the backend storage account name at initialization. It adds no payload keys. See the [Container Apps example](../examples/azure/devops/build_and_deploy_container_apps/basic/README.md).

---

## 🪪 License

Licensed under the **Universal Permissive License (UPL), Version 1.0**.  
See [LICENSE](../LICENSE) for details.

---

© 2026 FoggyKitchen.com — *Cloud. Code. Clarity.*

## OCI v2.0.0 compatibility

OCI examples declare informational `compatibility` metadata in their YAML payloads. Provider/runtime constraints and pinned module sources in Terraform files are authoritative. See the [OCI provider 9 migration guide](oci-provider-9-migration.md).
