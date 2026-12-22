variable "organization_url" {
  description = "Existing Azure DevOps organization URL."
  type        = string
  nullable    = false
  validation {
    condition     = can(regex("^https://dev[.]azure[.]com/[A-Za-z0-9_-]+/?$", var.organization_url))
    error_message = "Use an HTTPS Azure DevOps organization URL."
  }
}
variable "subscription_id" {
  description = "Existing Azure subscription UUID for the upstream ARM connection."
  type        = string
  nullable    = false
  validation {
    condition     = can(regex("^[[:xdigit:]]{8}(-[[:xdigit:]]{4}){3}-[[:xdigit:]]{12}$", var.subscription_id))
    error_message = "Provide a UUID."
  }
}
variable "subscription_name" {
  description = "Existing Azure subscription display name."
  type        = string
  nullable    = false
  validation {
    condition     = length(trimspace(var.subscription_name)) > 0
    error_message = "Provide a subscription display name."
  }
}

variable "tenant_id" {
  description = "Existing Entra tenant UUID for bootstrap authentication."
  type        = string
  nullable    = false
  validation {
    condition     = can(regex("^[[:xdigit:]]{8}(-[[:xdigit:]]{4}){3}-[[:xdigit:]]{12}$", var.tenant_id))
    error_message = "Provide a UUID."
  }
}

variable "github_source_token" {
  description = "Optional sensitive GitHub source PAT. Omit to use AZDO_GITHUB_SERVICE_CONNECTION_PAT."
  type        = string
  default     = null
  sensitive   = true
}
