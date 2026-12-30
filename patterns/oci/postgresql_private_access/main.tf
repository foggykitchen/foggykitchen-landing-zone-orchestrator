data "oci_identity_availability_domains" "this" {
  compartment_id = local.tenancy_ocid
}
data "oci_core_services" "osn" {
  filter {
    name   = "name"
    values = ["All .* Services In Oracle Services Network"]
    regex  = true
  }
}

resource "terraform_data" "guardrails" {
  lifecycle {
    precondition {
      condition     = try(cidrnetmask(local.vcn_cidr) != "" && split("/", local.vcn_cidr)[1] == "16", false)
      error_message = "Use an IPv4 /16 for the VCN."
    }
    precondition {
      condition     = contains(range(1, 9), local.instance_count)
      error_message = "Choose 1–8 nodes at creation."
    }
    precondition {
      condition     = try(contains(["14", "15", "16", "17"], tostring(local.pg.db_version)), false)
      error_message = "Specify db_version from 14 through 17."
    }
    precondition {
      condition     = try(trimspace(local.pg.admin_credentials.password_secret_id) != "" && can(regex("^[1-9][0-9]*$", local.pg.admin_credentials.password_secret_version)), false)
      error_message = "Supply a Vault secret ID and positive numeric version together."
    }
    precondition {
      condition     = alltrue([for k in ["admin_password", "instances_details", "primary_db_endpoint_private_ip", "replica_of", "replication"] : !contains(keys(local.pg), k)])
      error_message = "Unsupported credential, placement or replication field."
    }
    precondition {
      condition = length(local.bastion_allow_list) > 0 && alltrue([
        for cidr in local.bastion_allow_list : try(can(cidrnetmask(cidr)) && tonumber(split("/", cidr)[1]) > 0, false)
      ])
      error_message = "Bastion requires a nonempty IPv4 CIDR allow list. /0 is forbidden."
    }
    precondition {
      condition     = local.bastion_session_ttl >= 1800 && local.bastion_session_ttl <= 10800
      error_message = "Bastion session TTL must be between 1800 and 10800 seconds."
    }
    precondition {
      condition     = try(one(local.client.ssh_authorized_keys) == "__runtime_public_key__", false)
      error_message = "Use exactly one runtime SSH key placeholder."
    }
  }
}

module "vcn" {
  source                  = "git::https://github.com/foggykitchen/terraform-oci-fk-vcn.git?ref=v0.3.0"
  compartment_ocid        = local.compartment_ocid
  name                    = "${local.project_name}-vcn"
  dns_label               = "fkpg"
  vcn_cidr_blocks         = [local.vcn_cidr]
  create_internet_gateway = false
  create_nat_gateway      = true
  create_service_gateway  = true
  route_tables = {
    private = {
      route_rules = [
        { destination = "0.0.0.0/0", destination_type = "CIDR_BLOCK", network_entity_key = "nat_gateway" },
        { destination = "all-services", destination_type = "SERVICE_CIDR_BLOCK", network_entity_key = "service_gateway" }
      ]
    }
  }
  security_lists = {
    nsg_only = { display_name = "NSG-only", ingress_rules = [], egress_rules = [] }
    # The Bastion service-managed endpoint has no workload NSG attachment.
    bastion_endpoint = {
      display_name  = "Bastion endpoint egress"
      ingress_rules = []
      egress_rules = [
        { protocol = "6", destination = local.client_subnet_cidr, destination_type = "CIDR_BLOCK", tcp_options = { min = 22, max = 22 } },
      ]
    }
  }
  subnets       = local.subnets
  defined_tags  = local.defined_tags
  freeform_tags = local.freeform_tags
  depends_on    = [terraform_data.guardrails]
}
module "db_nsg" {
  source           = "git::https://github.com/foggykitchen/terraform-oci-fk-nsg.git?ref=v0.2.0"
  name             = "${local.project_name}-db-nsg"
  compartment_ocid = local.compartment_ocid
  vcn_id           = module.vcn.vcn_id
  security_rules   = local.db_security_rules
  defined_tags     = local.defined_tags
  freeform_tags    = local.freeform_tags
}
module "client_nsg" {
  source           = "git::https://github.com/foggykitchen/terraform-oci-fk-nsg.git?ref=v0.2.0"
  name             = "${local.project_name}-client-nsg"
  compartment_ocid = local.compartment_ocid
  vcn_id           = module.vcn.vcn_id
  security_rules   = local.client_security_rules
  defined_tags     = local.defined_tags
  freeform_tags    = local.freeform_tags
}
module "client_host" {
  source                   = "git::https://github.com/foggykitchen/terraform-oci-fk-compute.git?ref=v0.3.0"
  name                     = local.client_name
  tenancy_ocid             = local.tenancy_ocid
  compartment_ocid         = local.compartment_ocid
  availability_domain      = local.availability_domain
  subnet_id                = module.vcn.subnet_ids["client_private"]
  nsg_ids                  = [module.client_nsg.nsg_id]
  deployment_mode          = "instance"
  shape                    = try(local.client.shape, "VM.Standard.E4.Flex")
  operating_system         = try(local.client.operating_system, "Oracle Linux")
  operating_system_version = try(local.client.operating_system_version, "9")
  shape_config             = try(local.client.shape_config, { ocpus = 1, memory_in_gbs = 8 })
  assign_public_ip         = false
  ssh_authorized_keys      = local.client_ssh_keys
  user_data                = local.client_user_data
  agent_config = {
    are_all_plugins_disabled = false
    is_management_disabled   = false
    is_monitoring_disabled   = false
    plugins_config           = [{ name = "Bastion", desired_state = "ENABLED" }]
  }
  defined_tags  = local.defined_tags
  freeform_tags = local.freeform_tags
}
resource "time_sleep" "wait_for_bastion_plugin" {
  depends_on      = [module.client_host]
  create_duration = "600s"
  triggers        = { instance_id = module.client_host.instance_id }
}
module "bastion" {
  source                                     = "git::https://github.com/foggykitchen/terraform-oci-fk-bastion-service.git?ref=v0.2.0"
  depends_on                                 = [time_sleep.wait_for_bastion_plugin]
  name                                       = try(local.bastion.name, "fkpgbastionservice")
  compartment_ocid                           = local.compartment_ocid
  target_subnet_id                           = module.vcn.subnet_ids["bastion_private"]
  client_cidr_block_allow_list               = local.bastion_allow_list
  max_session_ttl_in_seconds                 = 10800
  create_session                             = local.bastion_create_session
  session_name                               = "${local.project_name}-client"
  session_type                               = "MANAGED_SSH"
  session_ttl_in_seconds                     = local.bastion_session_ttl
  ssh_public_key                             = local.client_ssh_keys[0]
  target_resource_id                         = module.client_host.instance_id
  target_resource_private_ip_address         = module.client_host.instance_private_ip
  target_resource_port                       = 22
  target_resource_operating_system_user_name = "opc"
  defined_tags                               = local.defined_tags
  freeform_tags                              = local.freeform_tags
}
module "pg" {
  source                      = "git::https://github.com/foggykitchen/terraform-oci-fk-pg.git?ref=v0.2.0"
  compartment_id              = local.compartment_ocid
  subnet_id                   = module.vcn.subnet_ids["db_private"]
  nsg_ids                     = [module.db_nsg.nsg_id]
  display_name                = local.pg.display_name
  db_version                  = try(local.pg.db_version, null)
  instance_count              = local.instance_count
  reader_endpoint_enabled     = local.reader_enabled
  admin_credentials           = local.pg.admin_credentials
  shape                       = try(local.pg.shape, null)
  instance_ocpu_count         = try(local.pg.instance_ocpu_count, null)
  instance_memory_size_in_gbs = try(local.pg.instance_memory_size_in_gbs, null)
  storage                     = try(local.pg.storage, null)
  configuration               = try(local.pg.configuration, null)
  backup_policy               = try(local.pg.backup_policy, null)
  pitr_policy                 = try(local.pg.pitr_policy, null)
  maintenance_window_start    = try(local.pg.maintenance_window_start, null)
  defined_tags                = local.defined_tags
  freeform_tags               = local.freeform_tags
  depends_on                  = [module.db_nsg]
}
