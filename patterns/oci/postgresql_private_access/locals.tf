locals {
  config = yamldecode(templatefile(var.payload_file, merge(var.payload_template_vars, {
    admin_ssh_public_key = "__runtime_public_key__"
  })))
  landing_zone = local.config.landing_zone
  cloud        = local.config.cloud
  network      = try(local.config.architecture.network, {})
  client       = try(local.config.workload.client, {})
  pg           = local.config.data.postgresql
  bastion      = local.config.access.bastion

  project_name           = try(local.landing_zone.name, "fk-oci-postgresql-private-access-dev")
  tenancy_ocid           = local.cloud.tenancy_ocid
  compartment_ocid       = local.cloud.compartment_ocid
  defined_tags           = try(local.landing_zone.defined_tags, {})
  freeform_tags          = try(local.landing_zone.freeform_tags, {})
  instance_count         = try(local.pg.instance_count, 1)
  reader_enabled         = try(local.pg.reader_endpoint_enabled, false)
  vcn_cidr               = local.network.vcn_cidr
  client_subnet_cidr     = cidrsubnet(local.vcn_cidr, 8, 1)
  db_subnet_cidr         = cidrsubnet(local.vcn_cidr, 8, 2)
  bastion_subnet_cidr    = cidrsubnet(local.vcn_cidr, 8, 3)
  availability_domain    = data.oci_identity_availability_domains.this.availability_domains[0].name
  client_name            = "${local.project_name}-client"
  client_ssh_keys        = [trimspace(var.admin_ssh_public_key)]
  bastion_allow_list     = local.bastion.client_cidr_allow_list
  bastion_create_session = try(local.bastion.create_session, true)
  bastion_session_ttl    = try(local.bastion.session_ttl_in_seconds, 3600)

  subnets = {
    for name, cidr in { client = local.client_subnet_cidr, db = local.db_subnet_cidr, bastion = local.bastion_subnet_cidr } :
    "${name}_private" => {
      cidr_block                    = cidr
      display_name                  = "${local.project_name}-${name}-private"
      dns_label                     = name
      route_table_key               = "private"
      security_list_keys            = [name == "bastion" ? "bastion_endpoint" : "nsg_only"]
      include_default_security_list = false
      prohibit_public_ip_on_vnic    = true
      prohibit_internet_ingress     = true
    }
  }
  postgres = { destination_port_range = { min = 5432, max = 5432 } }
  db_security_rules = [
    { name = "postgres", direction = "INGRESS", protocol = "6", source = module.client_nsg.nsg_id, source_type = "NETWORK_SECURITY_GROUP", tcp_options = local.postgres }
  ]
  client_security_rules = [
    { name = "bastion-ssh", direction = "INGRESS", protocol = "6", source = local.bastion_subnet_cidr, source_type = "CIDR_BLOCK", tcp_options = { destination_port_range = { min = 22, max = 22 } } },
    { name = "postgres", direction = "EGRESS", protocol = "6", destination = local.db_subnet_cidr, destination_type = "CIDR_BLOCK", tcp_options = local.postgres },
    { name = "https", direction = "EGRESS", protocol = "6", destination = "0.0.0.0/0", destination_type = "CIDR_BLOCK", tcp_options = { destination_port_range = { min = 443, max = 443 } } }
  ]
  client_user_data = base64encode("#cloud-config\npackages:\n  - postgresql\n")
}
