module "landing_zone" {
  source               = "../../../../../../../patterns/oci/postgresql_private_access"
  payload_file         = "${path.module}/landing-zone.yaml"
  admin_ssh_public_key = var.admin_ssh_public_key
  payload_template_vars = {
    tenancy_ocid            = var.tenancy_ocid
    compartment_ocid        = var.compartment_ocid
    workload_region         = var.workload_region
    operator_client_cidr    = var.operator_client_cidr
    vcn_cidr                = var.vcn_cidr
    password_secret_id      = var.password_secret_id
    password_secret_version = var.password_secret_version
  }
}
