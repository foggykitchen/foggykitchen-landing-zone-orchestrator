terraform {
  required_version = ">= 1.11.0"

  backend "azurerm" {
    resource_group_name = "rg-fk-devops-container-apps-state"
    container_name      = "tfstate"
    key                 = "container-apps/basic.tfstate"
    use_azuread_auth    = true
  }

  required_providers {
    azuread = {
      source  = "hashicorp/azuread"
      version = "= 3.10.0"
    }
    azuredevops = {
      source  = "microsoft/azuredevops"
      version = "= 1.16.0"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.0.0, < 5.0.0"
    }
  }
}

provider "azuredevops" {
  org_service_url = var.organization_url
}

provider "azuread" {
  tenant_id = var.tenant_id
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
  tenant_id       = var.tenant_id
}
