variable "payload_file" {
  description = "Path to the landing-zone YAML template."
  type        = string
}

variable "payload_template_vars" {
  description = "Non-secret provider and subscription settings rendered into the payload."
  type = object({
    organization_url  = string
    subscription_id   = string
    subscription_name = string
    tenant_id         = string
  })
}

variable "github_source_token" {
  description = "Optional sensitive GitHub source PAT. Omit to use AZDO_GITHUB_SERVICE_CONNECTION_PAT."
  type        = string
  default     = null
  sensitive   = true
}
