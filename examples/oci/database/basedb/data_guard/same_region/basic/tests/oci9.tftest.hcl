# Plan only: synthetic inputs and mocked providers; no tenancy access.
mock_provider "oci" {
  mock_data "oci_database_pluggable_databases" {
    defaults = { pluggable_databases = [] }
  }

  # Synthetic data only; no live cloud reads.
  mock_data "oci_core_services" {
    defaults = { services = [{ "cidr_block" : "all-fra-services-in-oracle-services-network", "description" : "mock-value", "id" : "mock-service", "name" : "All FRA Services In Oracle Services Network" }, { "cidr_block" : "oci-fra-objectstorage", "description" : "Object Storage", "id" : "mock-object-storage", "name" : "OCI FRA Object Storage" }] }
  }
  mock_data "oci_identity_availability_domains" {
    defaults = { availability_domains = [{ "compartment_id" : "ocid1.compartment.oc1..mock", "id" : "mock-ad-1", "name" : "MOCK:AD-1" }, { "compartment_id" : "ocid1.compartment.oc1..mock", "id" : "mock-ad-2", "name" : "MOCK:AD-2" }] }
  }
  mock_data "oci_core_images" {
    defaults = { images = [{ "agent_features" : [], "base_image_id" : "mock-value", "billable_size_in_gbs" : "mock-value", "compartment_id" : "mock-value", "create_image_allowed" : false, "defined_tags" : {}, "display_name" : "Mock Oracle Linux", "freeform_tags" : {}, "id" : "ocid1.image.oc1..mock", "image_source_details" : [], "instance_id" : "mock-value", "launch_mode" : "mock-value", "launch_options" : [], "listing_type" : "mock-value", "operating_system" : "Oracle Linux", "operating_system_version" : "9", "size_in_mbs" : "mock-value", "state" : "AVAILABLE", "time_created" : "mock-value" }] }
  }
  mock_data "oci_core_vnic_attachments" {
    defaults = { vnic_attachments = [{ "availability_domain" : "mock-value", "compartment_id" : "mock-value", "create_vnic_details" : [], "display_name" : "mock-value", "id" : "mock-vnic-attachment", "instance_id" : "mock-instance", "nic_index" : 1, "state" : "ATTACHED", "subnet_id" : "mock-value", "time_created" : "mock-value", "vlan_id" : "mock-value", "vlan_tag" : 1, "vnic_id" : "mock-vnic" }] }
  }
  mock_data "oci_core_private_ips" {
    defaults = { private_ips = [{ "availability_domain" : "mock-value", "cidr_prefix_length" : 1, "compartment_id" : "mock-value", "defined_tags" : {}, "display_name" : "mock-value", "freeform_tags" : {}, "hostname_label" : "mock-value", "id" : "mock-private-ip", "ip_address" : "10.0.0.10", "ip_state" : "mock-value", "ipv4subnet_cidr_at_creation" : "mock-value", "is_primary" : false, "is_reserved" : false, "lifetime" : "mock-value", "route_table_id" : "mock-value", "subnet_id" : "mock-value", "time_created" : "mock-value", "vlan_id" : "mock-value", "vnic_id" : "mock-vnic" }] }
  }

  mock_data "oci_database_db_nodes" {
    defaults = { "db_nodes" : [{ "additional_details" : "mock-value", "backup_ip_id" : "mock-value", "backup_ipv6id" : "mock-value", "backup_vnic2id" : "mock-value", "backup_vnic_id" : "mock-value", "compute_count" : 1, "compute_model" : "mock-value", "cpu_core_count" : 1, "db_node_id" : "mock-value", "db_node_storage_size_in_gbs" : 1, "db_server_id" : "mock-value", "db_system_id" : "mock-value", "defined_tags" : {}, "fault_domain" : "mock-value", "freeform_tags" : {}, "host_ip_id" : "mock-value", "host_ipv6id" : "mock-value", "hostname" : "mock-value", "id" : "ocid1.dbnode.oc1..mock", "is_os_patch_reboot_required" : false, "lifecycle_details" : "mock-value", "maintenance_type" : "mock-value", "memory_size_in_gbs" : 1, "software_storage_size_in_gb" : 1, "state" : "AVAILABLE", "system_tags" : {}, "time_created" : "mock-value", "time_maintenance_window_end" : "mock-value", "time_maintenance_window_start" : "mock-value", "total_cpu_core_count" : 1, "vnic2id" : "mock-value", "vnic_id" : "ocid1.vnic.oc1..mock" }] }
  }
  mock_data "oci_database_database" {
    defaults = { db_home_id = "ocid1.dbhome.oc1..mock", state = "AVAILABLE", connection_strings = [] }
  }
  mock_data "oci_core_vnic" {
    defaults = { private_ip_address = "10.130.20.10", public_ip_address = null }
  }
  mock_resource "oci_database_data_guard_association" {
    defaults = {
      id                             = "ocid1.dataguardassociation.oc1..mock"
      peer_database_id               = "ocid1.database.oc1..standby"
      peer_db_system_id              = "ocid1.dbsystem.oc1..standby"
      peer_data_guard_association_id = "ocid1.dataguardassociation.oc1..peer"
      peer_role                      = "PHYSICAL_STANDBY"
    }
  }
  mock_resource "oci_core_subnet" {
    defaults = { id = "ocid1.subnet.oc1..mock" }
  }
  mock_resource "oci_core_instance" {
    defaults = { id = "ocid1.instance.oc1..mock", private_ip = "10.130.10.10", public_ip = null }
  }
  mock_resource "oci_bastion_bastion" {
    defaults = { id = "ocid1.bastion.oc1..mock" }
  }
  mock_resource "oci_bastion_session" {
    defaults = { id = "ocid1.bastionsession.oc1..mock", ssh_metadata = { command = "ssh MOCK_SESSION_COMMAND" } }
  }
}
mock_provider "tls" {}
mock_provider "time" {}

variables {
  payload_file = "./landing-zone.yaml"
  payload_template_vars = {
    tenancy_ocid         = "ocid1.tenancy.oc1..mock"
    compartment_ocid     = "ocid1.compartment.oc1..mock"
    workload_region      = "eu-frankfurt-1"
    database_version     = "23.26.4.0.0"
    operator_client_cidr = "203.0.113.10/32"
  }
  tenancy_ocid          = "ocid1.tenancy.oc1..mock"
  compartment_ocid      = "ocid1.compartment.oc1..mock"
  user_ocid             = "ocid1.user.oc1..mock"
  fingerprint           = "mock"
  private_key_path      = "unused-by-mock"
  workload_region       = "eu-frankfurt-1"
  database_version      = "23.26.4.0.0"
  basedb_admin_password = "MockOnlyPassword123!"
  operator_client_cidr  = "203.0.113.10/32"
  admin_ssh_public_key  = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQMockOnly"
}
run "default_topology" {
  command = plan
  assert {
    condition     = length(output.primary.db_system_id) > 0 && length(output.standby.db_system_id) > 0 && length(output.bastion.bastion_id) > 0 && length(output.network.vcn_id) > 0
    error_message = "Compose one private primary/standby pair and one Bastion Service."
  }
  assert {
    condition     = toset(keys(output.primary)) == toset(["db_system_id", "database_id", "private_ips", "fqdn", "connection_strings", "pdb_connection_strings", "pdb_service"]) && toset(keys(output.standby)) == toset(["db_system_id", "database_id", "private_ips", "connection_strings", "pdb_connection_strings", "data_guard_role", "db_system_id_for_cleanup", "region", "cleanup_enabled"])
    error_message = "Preserve exact primary/standby contracts; never expose standby.pdb_service."
  }
  assert {
    condition     = output.standby.cleanup_enabled == false && output.standby.region == "eu-frankfurt-1" && output.data_guard.protection_mode == "MAXIMUM_PERFORMANCE" && output.data_guard.transport_type == "ASYNC"
    error_message = "Cleanup defaults off; both systems use the workload region and ASYNC DG."
  }
}
run "reject_public_operator" {
  command = plan
  variables { operator_client_cidr = "0.0.0.0/0" }
  expect_failures = [var.operator_client_cidr]
}
run "generated_ssh_key" {
  command = plan
  variables { admin_ssh_public_key = "" }
  assert {
    condition     = length(tls_private_key.generated) == 1
    error_message = "The lab key fallback must remain plannable."
  }
}
run "multi_ad_security" {
  command = plan
  module { source = "../../../../../../../patterns/oci/basedb_data_guard_same_region" }
  assert {
    condition     = local.primary_ad == "MOCK:AD-1" && local.standby_ad == "MOCK:AD-2"
    error_message = "Multi-AD default placement must separate ADs."
  }
  assert {
    condition     = !local.client_assign_public_ip && module.vcn.internet_gateway_id == null && alltrue([for subnet in module.vcn.subnets : subnet.prohibit_public_ip_on_vnic && subnet.prohibit_internet_ingress]) && alltrue([for subnet in values(local.subnets) : !subnet.include_default_security_list])
    error_message = "No workload public IP, Internet Gateway or default security list is allowed."
  }
  assert {
    condition     = length(local.db_security_rules) == 4 && alltrue([for rule in slice(local.db_security_rules, 0, 3) : rule.protocol == "6" && !rule.stateless && rule.tcp_options.destination_port_range.min == 1521 && rule.tcp_options.destination_port_range.max == 1521]) && local.db_security_rules[0].source == module.client_nsg.nsg_id && local.db_security_rules[0].source_type == "NETWORK_SECURITY_GROUP" && local.db_security_rules[0].direction == "INGRESS" && local.db_security_rules[1].source == local.db_subnet_cidr && local.db_security_rules[1].source_type == "CIDR_BLOCK" && local.db_security_rules[1].direction == "INGRESS" && local.db_security_rules[2].destination == local.db_subnet_cidr && local.db_security_rules[2].destination_type == "CIDR_BLOCK" && local.db_security_rules[2].direction == "EGRESS"
    error_message = "DB NSG permits exactly client-NSG SQL*Net and intra-DB redo rules on port 1521."
  }
  assert {
    condition     = length(local.client_security_rules) == 4 && local.client_security_rules[1].destination == module.db_nsg.nsg_id && local.client_security_rules[1].destination_type == "NETWORK_SECURITY_GROUP" && alltrue([for rule in local.client_security_rules : try(rule.direction == "INGRESS" ? rule.source != "0.0.0.0/0" : true, false)])
    error_message = "Client SQL*Net must target the DB NSG, with no public ingress or DB SSH grant."
  }
}
run "single_ad_distinct_fd" {
  command = plan
  module { source = "../../../../../../../patterns/oci/basedb_data_guard_same_region" }
  override_data {
    target = data.oci_identity_availability_domains.this
    values = { availability_domains = [{ compartment_id = "ocid1.compartment.oc1..mock", id = "mock-ad-1", name = "MOCK:AD-1" }] }
  }
  assert {
    condition     = local.primary_ad == local.standby_ad && local.primary_fault_domain == "FAULT-DOMAIN-1" && local.standby_fault_domain == "FAULT-DOMAIN-2"
    error_message = "Single-AD placement requires separated fault domains."
  }
}
run "reject_same_placement" {
  command = plan
  module { source = "../../../../../../../patterns/oci/basedb_data_guard_same_region" }
  variables { payload_file = "./tests/fixtures/same-placement.yaml" }
  plan_options { target = [terraform_data.guardrails] }
  expect_failures = [terraform_data.guardrails]
}
run "reject_standard" {
  command = plan
  module { source = "../../../../../../../patterns/oci/basedb_data_guard_same_region" }
  variables { payload_file = "./tests/fixtures/standard.yaml" }
  plan_options { target = [terraform_data.guardrails] }
  expect_failures = [terraform_data.guardrails]
}
run "reject_cmk_partial" {
  command = plan
  module { source = "../../../../../../../patterns/oci/basedb_data_guard_same_region" }
  variables { payload_file = "./tests/fixtures/cmk-partial.yaml" }
  plan_options { target = [terraform_data.guardrails] }
  expect_failures = [terraform_data.guardrails]
}
run "reject_cmk_version_only" {
  command = plan
  module { source = "../../../../../../../patterns/oci/basedb_data_guard_same_region" }
  variables { payload_file = "./tests/fixtures/cmk-version-only.yaml" }
  plan_options { target = [terraform_data.guardrails] }
  expect_failures = [terraform_data.guardrails]
}
run "reject_cleanup_empty_profile" {
  command = plan
  module { source = "../../../../../../../patterns/oci/basedb_data_guard_same_region" }
  variables { payload_file = "./tests/fixtures/cleanup-empty-profile.yaml" }
  plan_options { target = [terraform_data.guardrails] }
  expect_failures = [terraform_data.guardrails]
}
run "reject_cleanup_empty_region" {
  command = plan
  module { source = "../../../../../../../patterns/oci/basedb_data_guard_same_region" }
  variables { payload_file = "./tests/fixtures/cleanup-empty-region.yaml" }
  plan_options { target = [terraform_data.guardrails] }
  expect_failures = [terraform_data.guardrails]
}
run "reject_adg" {
  command = plan
  module { source = "../../../../../../../patterns/oci/basedb_data_guard_same_region" }
  variables { payload_file = "./tests/fixtures/adg.yaml" }
  plan_options { target = [terraform_data.guardrails] }
  expect_failures = [terraform_data.guardrails]
}
run "reject_sync" {
  command = plan
  module { source = "../../../../../../../patterns/oci/basedb_data_guard_same_region" }
  variables { payload_file = "./tests/fixtures/sync.yaml" }
  plan_options { target = [terraform_data.guardrails] }
  expect_failures = [terraform_data.guardrails]
}
run "cmk_full_pair" {
  command = plan
  module { source = "../../../../../../../patterns/oci/basedb_data_guard_same_region" }
  variables { payload_file = "./tests/fixtures/cmk-full.yaml" }
  assert {
    condition     = local.encryption.kms_key_id == "ocid1.key.oc1.eu-frankfurt-1.mock" && local.encryption.vault_id == "ocid1.vault.oc1.eu-frankfurt-1.mock"
    error_message = "CMK requires the full pair; planned child resource wiring is checked separately."
  }
}
run "cleanup_enabled" {
  command = plan
  module { source = "../../../../../../../patterns/oci/basedb_data_guard_same_region" }
  variables { payload_file = "./tests/fixtures/cleanup-enabled.yaml" }
  assert {
    condition     = output.standby.cleanup_enabled && output.standby.region == "eu-frankfurt-1" && local.standby_cleanup.oci_cli_profile == "DG_TEST"
    error_message = "Persist the enabled flag, selected OCI CLI profile and same-region target."
  }
}
run "primary_ad_override" {
  command = plan
  module { source = "../../../../../../../patterns/oci/basedb_data_guard_same_region" }
  variables { payload_file = "./tests/fixtures/ad-override.yaml" }
  assert {
    condition     = local.primary_ad == "MOCK:AD-2" && local.standby_ad == "MOCK:AD-1"
    error_message = "The default standby should select the next AD after the overridden primary."
  }
}
run "pdb_service_from_connection_string" {
  command = plan
  module { source = "./tests/fixtures/pdb_metadata" }
  override_data {
    target = module.basedb_primary.data.oci_database_pluggable_databases.this
    values = {
      pluggable_databases = [{
        compartment_id                       = null
        container_database_admin_password    = null
        container_database_id                = null
        convert_to_regular_trigger           = null
        defined_tags                         = null
        freeform_tags                        = null
        id                                   = null
        is_restricted                        = null
        kms_key_version_id                   = null
        lifecycle_details                    = null
        open_mode                            = null
        patch_version                        = null
        pdb_admin_password                   = null
        pdb_creation_type_details            = null
        pdb_node_level_details               = null
        pluggable_database_management_config = null
        refresh_trigger                      = null
        refreshable_clone_config             = null
        rotate_key_trigger                   = null
        should_create_pdb_backup             = null
        should_pdb_admin_account_be_locked   = null
        state                                = null
        system_tags                          = null
        tde_wallet_password                  = null
        time_created                         = null
        pdb_name                             = "PDB1"
        connection_strings = [{
          all_connection_strings = {}
          pdb_default            = "host.example:1521/PDB1.example"
          pdb_ip_default         = null
        }]
      }]
    }
  }
  assert {
    condition     = output.primary.pdb_service == "PDB1.example"
    error_message = "Extract the service from the full provider PDB connection string."
  }
  assert {
    condition     = output.primary.pdb_connection_strings["PDB1"][0].pdb_default == "host.example:1521/PDB1.example"
    error_message = "Preserve the complete PDB connection string keyed by PDB name."
  }
}
run "empty_pdb_list" {
  command = plan
  module { source = "./tests/fixtures/pdb_metadata" }
  override_data {
    target = module.basedb_primary.data.oci_database_pluggable_databases.this
    values = { pluggable_databases = [] }
  }
  assert {
    condition     = output.primary.pdb_service == null && length(output.primary.pdb_connection_strings) == 0
    error_message = "No PDBs must produce a null service and an empty connection map."
  }
}
run "empty_pdb_service" {
  command = plan
  module { source = "./tests/fixtures/pdb_metadata" }
  override_data {
    target = module.basedb_primary.data.oci_database_pluggable_databases.this
    values = {
      pluggable_databases = [{
        compartment_id                       = null
        container_database_admin_password    = null
        container_database_id                = null
        convert_to_regular_trigger           = null
        defined_tags                         = null
        freeform_tags                        = null
        id                                   = null
        is_restricted                        = null
        kms_key_version_id                   = null
        lifecycle_details                    = null
        open_mode                            = null
        patch_version                        = null
        pdb_admin_password                   = null
        pdb_creation_type_details            = null
        pdb_node_level_details               = null
        pluggable_database_management_config = null
        refresh_trigger                      = null
        refreshable_clone_config             = null
        rotate_key_trigger                   = null
        should_create_pdb_backup             = null
        should_pdb_admin_account_be_locked   = null
        state                                = null
        system_tags                          = null
        tde_wallet_password                  = null
        time_created                         = null
        pdb_name                             = "PDB1"
        connection_strings = [{
          all_connection_strings = {}
          pdb_default            = ""
          pdb_ip_default         = null
        }]
      }]
    }
  }
  assert {
    condition     = output.primary.pdb_service == null
    error_message = "An empty provider service must yield null."
  }
  assert {
    condition     = output.primary.pdb_connection_strings["PDB1"][0].pdb_default == ""
    error_message = "Preserve the complete PDB connection string keyed by PDB name."
  }
}
