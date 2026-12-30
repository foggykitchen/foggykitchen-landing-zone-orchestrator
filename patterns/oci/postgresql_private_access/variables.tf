variable "payload_file" {
  description = "Path to the landing zone YAML template."
  type        = string
}
variable "payload_template_vars" {
  description = "Non-secret, plan-known variables for the YAML template. Supply the SSH key separately."
  type        = map(string)
  default     = {}
}
variable "admin_ssh_public_key" {
  description = "Runtime public key shared by the client and Managed SSH session."
  type        = string
  nullable    = false
  validation {
    condition     = can(regex("^(ssh-|ecdsa-)[^[:space:]]+ [^[:space:]]+[^\n\r]*$", trimspace(var.admin_ssh_public_key)))
    error_message = "Supply exactly one OpenSSH public key."
  }
}
