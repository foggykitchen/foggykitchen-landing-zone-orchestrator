resource "azurerm_resource_group" "foggykitchen_rg" {
  name     = local.cloud.resource_group.name
  location = local.cloud.location
  tags     = local.tags
}

module "log_analytics" {
  source = "git::https://github.com/foggykitchen/terraform-az-fk-log-analytics.git?ref=v1.0.0"

  name                = local.config.architecture.log_analytics.name
  resource_group_name = azurerm_resource_group.foggykitchen_rg.name
  location            = azurerm_resource_group.foggykitchen_rg.location
  tags                = local.tags
  retention_in_days   = 30
  daily_quota_gb      = 0.1
}

module "acr" {
  source = "git::https://github.com/foggykitchen/terraform-az-fk-acr.git?ref=v0.2.2"

  acr_name                      = "${local.config.architecture.acr.name_prefix}${substr(sha256(azurerm_resource_group.foggykitchen_rg.id), 0, 10)}"
  resource_group_name           = azurerm_resource_group.foggykitchen_rg.name
  location                      = azurerm_resource_group.foggykitchen_rg.location
  tags                          = local.tags
  sku                           = "Basic"
  public_network_access_enabled = true
  admin_enabled                 = false
}

module "identity" {
  source = "git::https://github.com/foggykitchen/terraform-az-fk-managed-identity.git?ref=v0.1.0"

  name                = local.app.pull_identity_name
  resource_group_name = azurerm_resource_group.foggykitchen_rg.name
  location            = azurerm_resource_group.foggykitchen_rg.location
  tags                = local.tags
}

module "container_app" {
  source = "git::https://github.com/foggykitchen/terraform-az-fk-container-apps.git?ref=v0.3.0"

  name                           = local.app.name
  environment_name               = local.app.environment_name
  resource_group_name            = azurerm_resource_group.foggykitchen_rg.name
  location                       = azurerm_resource_group.foggykitchen_rg.location
  tags                           = local.tags
  log_analytics_workspace_id     = module.log_analytics.id
  deployment_managed_by_pipeline = true
  workload_profiles = [{
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }]
  workload_profile_name = "Consumption"

  identity = {
    type         = "UserAssigned"
    identity_ids = [module.identity.id]
  }
  registries = [{
    server   = module.acr.acr_login_server
    identity = module.identity.id
  }]
  containers = [{
    name = "hello"
    # Bootstrap only; YAML deploys the tested application image from ACR.
    image  = "mcr.microsoft.com/azuredocs/containerapps-helloworld:latest"
    cpu    = 0.25
    memory = "0.5Gi"
  }]
  min_replicas = 0
  max_replicas = 1
  ingress = {
    external_enabled = true
    target_port      = 80
    transport        = "auto"
  }

  depends_on = [module.acr_pull]
}

module "devops" {
  source = "git::https://github.com/foggykitchen/terraform-az-fk-devops.git?ref=v0.2.0"

  project_name                     = local.devops.project.name
  github_service_connection_tokens = var.github_source_token == null ? {} : { hello_world = var.github_source_token }
  github_service_connections = {
    hello_world = { name = "fk-github-hello-world" }
  }

  service_connection = {
    name              = "fk-azure-oidc"
    subscription_id   = local.cloud.subscription_id
    subscription_name = local.cloud.subscription_name
  }

  variable_groups = {
    configuration = {
      name         = "fk-configuration"
      allow_access = false
      variables = {
        environment       = local.tags.environment
        acrName           = module.acr.acr_name
        acrLoginServer    = module.acr.acr_login_server
        resourceGroupName = azurerm_resource_group.foggykitchen_rg.name
        containerAppName  = module.container_app.name
        applicationUrl    = "https://${module.container_app.fqdn}"
      }
    }
  }
}

module "acr_pull" {
  source = "git::https://github.com/foggykitchen/terraform-az-fk-rbac.git?ref=v0.1.4"

  scope                = module.acr.acr_id
  principal_id         = module.identity.principal_id
  role_definition_name = "AcrPull"
}

module "pipeline_push" {
  source = "git::https://github.com/foggykitchen/terraform-az-fk-rbac.git?ref=v0.1.4"

  scope                = module.acr.acr_id
  principal_id         = module.devops.principal_id
  role_definition_name = "AcrPush"
}

module "pipeline_deploy" {
  source = "git::https://github.com/foggykitchen/terraform-az-fk-rbac.git?ref=v0.1.4"

  scope                = module.container_app.id
  principal_id         = module.devops.principal_id
  role_definition_name = "Contributor"
}

module "pipeline_read" {
  source = "git::https://github.com/foggykitchen/terraform-az-fk-rbac.git?ref=v0.1.4"

  scope                = azurerm_resource_group.foggykitchen_rg.id
  principal_id         = module.devops.principal_id
  role_definition_name = "Reader"
}
