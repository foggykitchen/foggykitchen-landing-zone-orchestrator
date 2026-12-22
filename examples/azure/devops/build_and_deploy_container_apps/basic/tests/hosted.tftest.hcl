mock_provider "azurerm" {
  mock_resource "azurerm_resource_group" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-fk-devops-container-apps"
    }
  }
  mock_resource "azurerm_container_registry" {
    defaults = {
      id           = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-fk-devops-container-apps/providers/Microsoft.ContainerRegistry/registries/mockregistry"
      login_server = "mockregistry.azurecr.io"
    }
  }
  mock_resource "azurerm_user_assigned_identity" {
    defaults = {
      id           = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-fk-devops-container-apps/providers/Microsoft.ManagedIdentity/userAssignedIdentities/mockpull"
      principal_id = "00000000-0000-0000-0000-000000000003"
    }
  }
  mock_resource "azurerm_container_app_environment" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-fk-devops-container-apps/providers/Microsoft.App/managedEnvironments/mockenv"
    }
  }
  mock_resource "azurerm_container_app" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-fk-devops-container-apps/providers/Microsoft.App/containerApps/mockapp"
    }
  }
  mock_resource "azurerm_log_analytics_workspace" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/rg-fk-devops-container-apps/providers/Microsoft.OperationalInsights/workspaces/mocklogs"
    }
  }
}

mock_provider "azuread" {
  mock_data "azuread_client_config" {
    defaults = {
      object_id = "00000000-0000-0000-0000-000000000009"
      tenant_id = "00000000-0000-0000-0000-000000000002"
    }
  }
  mock_resource "azuread_application" {
    defaults = {
      id        = "/applications/00000000-0000-0000-0000-000000000004"
      client_id = "00000000-0000-0000-0000-000000000004"
    }
  }
  mock_resource "azuread_service_principal" {
    defaults = {
      object_id = "00000000-0000-0000-0000-000000000005"
    }
  }
}

mock_provider "azuredevops" {
  mock_resource "azuredevops_project" {
    defaults = {
      id = "00000000-0000-0000-0000-000000000006"
    }
  }
  mock_resource "azuredevops_serviceendpoint_github" {
    defaults = {
      id = "00000000-0000-0000-0000-000000000007"
    }
  }
  mock_resource "azuredevops_variable_group" {
    defaults = {
      id = "11"
    }
  }
  mock_resource "azuredevops_build_definition" {
    defaults = {
      id = "12"
    }
  }
}

variables {
  github_source_token = "MOCK_ONLY"
  subscription_id     = "00000000-0000-0000-0000-000000000001"
  tenant_id           = "00000000-0000-0000-0000-000000000002"
  subscription_name   = "Mock subscription"
  organization_url    = "https://dev.azure.com/REPLACE_ORG"
}

run "shared_infrastructure" {
  command = plan
  module { source = "./tests/fixtures/shared_infrastructure" }
  variables {
    payload_file = "./landing-zone.yaml"
    payload_template_vars = {
      organization_url  = "https://dev.azure.com/REPLACE_ORG"
      subscription_name = "Mock subscription"
      subscription_id   = "00000000-0000-0000-0000-000000000001"
      tenant_id         = "00000000-0000-0000-0000-000000000002"
    }
  }
}

# Exercise the definition and its permissions with the upstream module's typed output contract.
run "hosted_pipeline" {
  command = plan
  assert {
    condition     = output.pipeline_id == "12" && output.acr_login_server == "mockregistry.azurecr.io"
    error_message = "The wrapper must expose the registered pipeline and its registry."
  }
  override_module {
    target = module.landing_zone.module.devops
    outputs = {
      project_id                    = "00000000-0000-0000-0000-000000000006"
      principal_id                  = "00000000-0000-0000-0000-000000000005"
      github_service_connection_ids = { hello_world = "00000000-0000-0000-0000-000000000007" }
      service_connection_id         = "00000000-0000-0000-0000-000000000008"
      variable_group_ids            = { configuration = 11 }
    }
  }
}

run "reject_subscription_id" {
  command = plan
  variables { subscription_id = "invalid" }
  plan_options { target = [module.landing_zone.azurerm_resource_group.foggykitchen_rg] }
  expect_failures = [var.subscription_id]
}

run "reject_tenant_id" {
  command = plan
  variables { tenant_id = "invalid" }
  plan_options { target = [module.landing_zone.azurerm_resource_group.foggykitchen_rg] }
  expect_failures = [var.tenant_id]
}

run "reject_organization_url" {
  command = plan
  variables { organization_url = "http://example.invalid" }
  plan_options { target = [module.landing_zone.azurerm_resource_group.foggykitchen_rg] }
  expect_failures = [var.organization_url]
}

run "reject_subscription_name" {
  command = plan
  variables { subscription_name = " " }
  plan_options { target = [module.landing_zone.azurerm_resource_group.foggykitchen_rg] }
  expect_failures = [var.subscription_name]
}
