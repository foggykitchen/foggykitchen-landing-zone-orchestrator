mock_provider "oci" {
  mock_data "oci_core_services" {
    defaults = { services = [{ "cidr_block" : "all-fra-services-in-oracle-services-network", "description" : "mock-value", "id" : "mock-service", "name" : "All FRA Services In Oracle Services Network" }] }
  }
  mock_data "oci_identity_availability_domains" {
    defaults = { availability_domains = [{ "compartment_id" : "ocid1.compartment.oc1..mock", "id" : "mock-ad", "name" : "MOCK:EU-FRANKFURT-1-AD-1" }] }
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

mock_provider "time" {}

variables {
  tenancy_ocid            = "ocid1.tenancy.oc1..mock"
  compartment_ocid        = "ocid1.compartment.oc1..mock"
  user_ocid               = "ocid1.user.oc1..mock"
  fingerprint             = "mock"
  private_key_path        = "unused-by-mock"
  workload_region         = "eu-frankfurt-1"
  vcn_cidr                = "10.0.0.0/16"
  operator_client_cidr    = "203.0.113.1/32"
  admin_ssh_public_key    = "ssh-rsa MockOnly"
  password_secret_id      = "ocid1.vaultsecret.oc1..mock"
  password_secret_version = "2"
}

run "topology" {
  command = plan
  assert {
    condition     = output.postgresql_private_access.instance_count == 3
    error_message = "Unexpected creation count."
  }
}

run "reject_zero" {
  command = plan
  module { source = "../../../../../../../patterns/oci/postgresql_private_access" }
  variables {
    payload_file = "./tests/invalid.yaml.tftpl"
    payload_template_vars = {
      operator = "203.0.113.1/32"
      pg       = jsonencode({ "display_name" : "mock", "admin_credentials" : { "username" : "mockadmin", "password_secret_id" : "ocid1.vaultsecret.oc1..mock", "password_secret_version" : "2" }, "db_version" : "16", "instance_count" : 0 })
    }
  }
  plan_options { target = [terraform_data.guardrails] }
  expect_failures = [terraform_data.guardrails]
}

run "reject_nine" {
  command = plan
  module { source = "../../../../../../../patterns/oci/postgresql_private_access" }
  variables {
    payload_file = "./tests/invalid.yaml.tftpl"
    payload_template_vars = {
      operator = "203.0.113.1/32"
      pg       = jsonencode({ "display_name" : "mock", "admin_credentials" : { "username" : "mockadmin", "password_secret_id" : "ocid1.vaultsecret.oc1..mock", "password_secret_version" : "2" }, "db_version" : "16", "instance_count" : 9 })
    }
  }
  plan_options { target = [terraform_data.guardrails] }
  expect_failures = [terraform_data.guardrails]
}

run "reject_public_bastion" {
  command = plan
  module { source = "../../../../../../../patterns/oci/postgresql_private_access" }
  variables {
    payload_file = "./tests/invalid.yaml.tftpl"
    payload_template_vars = {
      operator = "0.0.0.0/0"
      pg       = jsonencode({ "display_name" : "mock", "admin_credentials" : { "username" : "mockadmin", "password_secret_id" : "ocid1.vaultsecret.oc1..mock", "password_secret_version" : "2" }, "db_version" : "16", "instance_count" : 1 })
    }
  }
  plan_options { target = [terraform_data.guardrails] }
  expect_failures = [terraform_data.guardrails]
}

run "reject_missing_version" {
  command = plan
  module { source = "../../../../../../../patterns/oci/postgresql_private_access" }
  variables {
    payload_file = "./tests/invalid.yaml.tftpl"
    payload_template_vars = {
      operator = "203.0.113.1/32"
      pg       = jsonencode({ "display_name" : "mock", "admin_credentials" : { "username" : "mockadmin", "password_secret_id" : "ocid1.vaultsecret.oc1..mock" }, "db_version" : "16", "instance_count" : 1 })
    }
  }
  plan_options { target = [terraform_data.guardrails] }
  expect_failures = [terraform_data.guardrails]
}

run "reject_missing_db_version" {
  command = plan
  module { source = "../../../../../../../patterns/oci/postgresql_private_access" }
  variables {
    payload_file = "./tests/invalid.yaml.tftpl"
    payload_template_vars = {
      operator = "203.0.113.1/32"
      pg       = jsonencode({ "display_name" : "mock", "admin_credentials" : { "username" : "mockadmin", "password_secret_id" : "ocid1.vaultsecret.oc1..mock", "password_secret_version" : "2" }, "instance_count" : 1 })
    }
  }
  plan_options { target = [terraform_data.guardrails] }
  expect_failures = [terraform_data.guardrails]
}
