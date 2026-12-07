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
      condition     = contains(["ENTERPRISE_EDITION", "ENTERPRISE_EDITION_HIGH_PERFORMANCE", "ENTERPRISE_EDITION_EXTREME_PERFORMANCE"], local.database_edition)
      error_message = "Data Guard requires a supported Enterprise Edition; STANDARD_EDITION is forbidden."
    }
    precondition {
      condition     = local.protection_mode == "MAXIMUM_PERFORMANCE" && local.transport_type == "ASYNC" && !try(local.data_guard.active_data_guard, false)
      error_message = "Use MAXIMUM_PERFORMANCE/ASYNC with Active Data Guard disabled."
    }
    precondition {
      condition     = contains(local.ad_names, local.primary_ad) && contains(local.ad_names, local.standby_ad) && alltrue([for fd in [local.primary_fault_domain, local.standby_fault_domain] : contains(["FAULT-DOMAIN-1", "FAULT-DOMAIN-2", "FAULT-DOMAIN-3"], fd)]) && (local.primary_ad != local.standby_ad || local.primary_fault_domain != local.standby_fault_domain)
      error_message = "Select valid regional ADs/FDs; systems in the same AD must use different fault domains."
    }
    precondition {
      condition     = local.encryption.kms_key_version_id == null ? true : local.encryption.kms_key_id != null && local.encryption.vault_id != null && try(length(trimspace(local.encryption.kms_key_version_id)) > 0, false)
      error_message = "A CMK version requires a complete Vault/key pair and a nonempty version."
    }
    precondition {
      condition     = can(regex("^[a-z][a-z0-9-]+$", local.workload_region)) && (local.standby_cleanup.oci_cli_profile == null ? true : length(trimspace(local.standby_cleanup.oci_cli_profile)) > 0)
      error_message = "Cleanup needs a valid workload region; its OCI CLI profile must be null (external default auth) or nonempty."
    }
    precondition {
      condition     = try(alltrue([for subnet in [local.client_subnet_cidr, local.db_subnet_cidr] : can(cidrnetmask(subnet)) && tonumber(split("/", subnet)[1]) >= tonumber(split("/", local.vcn_cidr)[1]) && cidrhost("${cidrhost(subnet, 0)}/${split("/", local.vcn_cidr)[1]}", 0) == cidrhost(local.vcn_cidr, 0)]) && cidrhost("${cidrhost(local.client_subnet_cidr, 0)}/${min(tonumber(split("/", local.client_subnet_cidr)[1]), tonumber(split("/", local.db_subnet_cidr)[1]))}", 0) != cidrhost("${cidrhost(local.db_subnet_cidr, 0)}/${min(tonumber(split("/", local.client_subnet_cidr)[1]), tonumber(split("/", local.db_subnet_cidr)[1]))}", 0), false)
      error_message = "Use two non-overlapping IPv4 subnets inside the VCN."
    }
    precondition {
      condition     = (try(local.basedb.encryption.vault_id, null) == null) == (try(local.basedb.encryption.kms_key_id, null) == null)
      error_message = "BaseDB encryption requires vault_id and kms_key_id together, or both null."
    }
    precondition {
      condition = length(local.bastion_allow_list) > 0 && alltrue([
        for cidr in local.bastion_allow_list : try(can(cidrnetmask(cidr)) && tonumber(split("/", cidr)[1]) > 0, false)
      ])
      error_message = "Bastion requires a nonempty IPv4 CIDR allow list; /0 is forbidden."
    }
    precondition {
      condition     = local.bastion_session_ttl >= 1800 && local.bastion_session_ttl <= 10800
      error_message = "Bastion session TTL must be between 1800 and 10800 seconds."
    }
    precondition {
      condition     = local.basedb.admin_password == "__runtime_password__" && length(local.client_ssh_keys) == 1
      error_message = "Use the runtime password placeholder and exactly one shared client SSH key."
    }
  }
}

module "vcn" {
  source                  = "git::https://github.com/foggykitchen/terraform-oci-fk-vcn.git?ref=v0.3.0"
  compartment_ocid        = local.compartment_ocid
  name                    = "${local.project_name}-vcn"
  dns_label               = "fkbasedbdg"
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
    # Permit SSH to the validation host only; DB ingress stays in its NSG.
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
  availability_domain      = local.primary_ad
  subnet_id                = module.vcn.subnet_ids["client_private"]
  nsg_ids                  = [module.client_nsg.nsg_id]
  deployment_mode          = "instance"
  shape                    = try(local.client.shape, "VM.Standard.E5.Flex")
  operating_system         = try(local.client.operating_system, "Oracle Linux")
  operating_system_version = try(local.client.operating_system_version, "9")
  shape_config             = try(local.client.shape_config, { ocpus = 1, memory_in_gbs = 8 })
  assign_public_ip         = local.client_assign_public_ip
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
  depends_on    = [module.client_nsg]
}
resource "time_sleep" "wait_for_bastion_plugin" {
  depends_on      = [module.client_host]
  create_duration = "600s"
  triggers        = { instance_id = module.client_host.instance_id }
}
module "bastion" {
  source                                     = "git::https://github.com/foggykitchen/terraform-oci-fk-bastion-service.git?ref=v0.2.0"
  depends_on                                 = [time_sleep.wait_for_bastion_plugin]
  name                                       = try(local.bastion.name, "fkbasedbdgbastion")
  compartment_ocid                           = local.compartment_ocid
  target_subnet_id                           = module.vcn.subnet_ids["client_private"]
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
module "basedb_primary" {
  source                  = "git::https://github.com/foggykitchen/terraform-oci-fk-basedb.git?ref=v0.2.1"
  providers               = { oci = oci, oci.target = oci }
  role                    = "PRIMARY"
  compartment_id          = local.compartment_ocid
  availability_domain     = local.primary_ad
  fault_domains           = [local.primary_fault_domain]
  subnet_id               = module.vcn.subnet_ids["db_private"]
  nsg_ids                 = [module.db_nsg.nsg_id]
  display_name            = try(local.basedb.primary_display_name, "${local.project_name}-primary")
  hostname                = local.primary_hostname
  shape                   = try(local.basedb.shape, "VM.BaseDB.x86")
  compute_model           = try(local.basedb.compute_model, "ECPU")
  compute_count           = try(local.basedb.compute_count, 4)
  data_storage_size_in_gb = try(local.basedb.data_storage_size_in_gb, 256)
  database_edition        = local.database_edition
  license_model           = try(local.basedb.license_model, "LICENSE_INCLUDED")
  database_name           = local.basedb.database_name
  pdb_name                = local.basedb.pdb_name
  database_version        = local.basedb.database_version
  auto_backup_enabled     = try(local.basedb.auto_backup_enabled, false)
  kms_key_id              = try(local.basedb.encryption.kms_key_id, null)
  vault_id                = try(local.basedb.encryption.vault_id, null)
  kms_key_version_id      = try(local.basedb.encryption.kms_key_version_id, null)
  admin_password          = var.basedb_admin_password
  ssh_public_keys         = local.client_ssh_keys
  defined_tags            = local.defined_tags
  freeform_tags           = local.freeform_tags
  depends_on              = [module.db_nsg]
}

module "basedb_standby" {
  source                       = "git::https://github.com/foggykitchen/terraform-oci-fk-basedb.git?ref=v0.2.1"
  providers                    = { oci = oci, oci.target = oci }
  role                         = "STANDBY"
  compartment_id               = local.compartment_ocid
  availability_domain          = local.standby_ad
  fault_domains                = [local.standby_fault_domain]
  subnet_id                    = module.vcn.subnet_ids["db_private"]
  nsg_ids                      = [module.db_nsg.nsg_id]
  display_name                 = try(local.basedb.standby_display_name, "${local.project_name}-standby")
  hostname                     = local.standby_hostname
  shape                        = try(local.basedb.shape, "VM.BaseDB.x86")
  compute_model                = try(local.basedb.compute_model, "ECPU")
  compute_count                = try(local.basedb.compute_count, 4)
  license_model                = try(local.basedb.license_model, "LICENSE_INCLUDED")
  admin_password               = var.basedb_admin_password
  primary_database_id          = module.basedb_primary.database_id
  protection_mode              = local.protection_mode
  transport_type               = local.transport_type
  is_active_data_guard_enabled = false
  standby_region_hint          = local.workload_region
  standby_cleanup              = local.standby_cleanup
  # OCI inherits version, edition, SSH keys, storage and the primary TDE key.
  # Do not pass CMK inputs to STANDBY.
  delete_standby_db_home_on_delete = true
  defined_tags                     = local.defined_tags
  freeform_tags                    = local.freeform_tags
  depends_on                       = [module.db_nsg]
}
