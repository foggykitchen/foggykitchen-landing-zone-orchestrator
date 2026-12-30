variable "tenancy_ocid" {
  type = string
}
variable "user_ocid" {
  type = string
}
variable "fingerprint" {
  type = string
}
variable "private_key_path" {
  type = string
}
variable "compartment_ocid" {
  type = string
}
variable "workload_region" {
  type = string
}
variable "admin_ssh_public_key" { type = string }
variable "operator_client_cidr" { type = string }
variable "vcn_cidr" { type = string }
variable "password_secret_id" { type = string }
variable "password_secret_version" { type = string }
