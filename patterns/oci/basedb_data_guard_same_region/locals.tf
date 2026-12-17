locals {
  # Keep the topology plan-known even when TLS generates the key during apply.
  # Real passwords never pass through templatefile/yamldecode.
  config = yamldecode(templatefile(var.payload_file, merge(var.payload_template_vars, {
    basedb_admin_password = "__runtime_password__"
    admin_ssh_public_key  = "__runtime_public_key__"
  })))
  landing_zone     = local.config.landing_zone
  cloud            = local.config.cloud
  network          = try(local.config.architecture.network, {})
  client           = try(local.config.workload.client, {})
  basedb           = local.config.data.basedb
  bastion          = local.config.access.bastion
  data_guard       = try(local.config.data.data_guard, {})
  workload_region  = local.cloud.workload_region
  database_edition = try(local.basedb.database_edition, "ENTERPRISE_EDITION")
  protection_mode  = try(local.data_guard.protection_mode, "MAXIMUM_PERFORMANCE")
  transport_type   = try(local.data_guard.transport_type, "ASYNC")
  standby_cleanup = {
    enabled         = try(local.data_guard.standby_cleanup.enabled, false)
    oci_cli_profile = try(local.data_guard.standby_cleanup.oci_cli_profile, null)
  }
  encryption = {
    vault_id           = try(local.basedb.encryption.vault_id, null)
    kms_key_id         = try(local.basedb.encryption.kms_key_id, null)
    kms_key_version_id = try(local.basedb.encryption.kms_key_version_id, null)
  }
  ad_names = [for ad in data.oci_identity_availability_domains.this.availability_domains : ad.name]
  # Match the Frankfurt AD-3/AD-1 placement recorded by example 02. AD names have tenancy prefixes.
  frankfurt_ad3 = one([for ad in local.ad_names : ad if endswith(ad, "-AD-3") && local.workload_region == "eu-frankfurt-1"])
  primary_ad    = coalesce(try(local.basedb.primary_ad, null), local.frankfurt_ad3, local.ad_names[0])
  # Prefer the next AD after the selected primary; in a one-AD region both use it.
  standby_ad           = coalesce(try(local.basedb.standby_ad, null), local.ad_names[(try(index(local.ad_names, local.primary_ad), 0) + 1) % length(local.ad_names)])
  primary_fault_domain = coalesce(try(local.basedb.primary_fault_domain, null), "FAULT-DOMAIN-1")
  standby_fault_domain = coalesce(try(local.basedb.standby_fault_domain, null), "FAULT-DOMAIN-2")
  primary_hostname     = try(local.basedb.primary_hostname, "fkprimary")
  standby_hostname     = try(local.basedb.standby_hostname, "fkstandby")
  db_fqdn              = "${local.primary_hostname}.database.fkbasedbdg.oraclevcn.com"

  project_name       = try(local.landing_zone.name, "fk-oci-basedb-dg-same-region-dev")
  tenancy_ocid       = local.cloud.tenancy_ocid
  compartment_ocid   = local.cloud.compartment_ocid
  defined_tags       = try(local.landing_zone.defined_tags, {})
  freeform_tags      = try(local.landing_zone.freeform_tags, {})
  vcn_cidr           = try(local.network.vcn_cidr, "10.30.0.0/16")
  client_subnet_cidr = try(local.network.client_subnet_cidr, "10.30.0.0/24")
  db_subnet_cidr     = try(local.network.db_subnet_cidr, "10.30.1.0/24")


  client_name             = try(local.client.name, "${local.project_name}-client")
  client_assign_public_ip = false
  client_ssh_keys = [for key in local.client.ssh_authorized_keys :
    key == "__runtime_public_key__" ? trimspace(var.admin_ssh_public_key) : trimspace(key)
  ]
  bastion_allow_list     = local.bastion.client_cidr_allow_list
  bastion_create_session = try(local.bastion.create_session, true)
  bastion_session_ttl    = try(local.bastion.session_ttl_in_seconds, 3600)

  subnets = {
    client_private = {
      cidr_block                    = local.client_subnet_cidr
      display_name                  = "${local.project_name}-client-private"
      dns_label                     = "client"
      route_table_key               = "private"
      security_list_keys            = ["bastion_endpoint"]
      include_default_security_list = false
      prohibit_public_ip_on_vnic    = true
      prohibit_internet_ingress     = true
    }
    db_private = {
      cidr_block                    = local.db_subnet_cidr
      display_name                  = "${local.project_name}-db-private"
      dns_label                     = "database"
      route_table_key               = "private"
      security_list_keys            = ["nsg_only"]
      include_default_security_list = false
      prohibit_public_ip_on_vnic    = true
      prohibit_internet_ingress     = true
    }
  }
  db_security_rules = [
    { name = "client-ssh", direction = "INGRESS", protocol = "6", source = local.client_subnet_cidr, source_type = "CIDR_BLOCK", tcp_options = { destination_port_range = { min = 22, max = 22 } } },
    { name = "client-sqlnet", direction = "INGRESS", protocol = "6", source = local.client_subnet_cidr, source_type = "CIDR_BLOCK", tcp_options = { destination_port_range = { min = 1521, max = 1521 } } },
    { name = "redo-ingress", direction = "INGRESS", protocol = "6", source = local.db_subnet_cidr, source_type = "CIDR_BLOCK", tcp_options = { destination_port_range = { min = 1521, max = 1521 } } },
    { name = "redo-egress", direction = "EGRESS", protocol = "6", destination = local.db_subnet_cidr, destination_type = "CIDR_BLOCK", tcp_options = { destination_port_range = { min = 1521, max = 1521 } } },
    { name = "https", direction = "EGRESS", protocol = "6", destination = "0.0.0.0/0", destination_type = "CIDR_BLOCK", tcp_options = { destination_port_range = { min = 443, max = 443 } } },
    { name = "pmtud", direction = "INGRESS", protocol = "1", source = "0.0.0.0/0", source_type = "CIDR_BLOCK", icmp_options = { type = 3, code = 4 } }
  ]
  # Managed SSH originates at the endpoint in the private client subnet.
  client_security_rules = [
    { name = "bastion-ssh", direction = "INGRESS", protocol = "6", source = local.client_subnet_cidr, source_type = "CIDR_BLOCK", tcp_options = { destination_port_range = { min = 22, max = 22 } } },
    { name = "db-ssh", direction = "EGRESS", protocol = "6", destination = local.db_subnet_cidr, destination_type = "CIDR_BLOCK", tcp_options = { destination_port_range = { min = 22, max = 22 } } },
    { name = "db-sqlnet", direction = "EGRESS", protocol = "6", destination = local.db_subnet_cidr, destination_type = "CIDR_BLOCK", tcp_options = { destination_port_range = { min = 1521, max = 1521 } } },
    { name = "https", direction = "EGRESS", protocol = "6", destination = "0.0.0.0/0", destination_type = "CIDR_BLOCK", tcp_options = { destination_port_range = { min = 443, max = 443 } } },
    { name = "pmtud", direction = "INGRESS", protocol = "1", source = "0.0.0.0/0", source_type = "CIDR_BLOCK", icmp_options = { type = 3, code = 4 } }
  ]
  default_client_user_data = <<-EOT
    #cloud-config
    packages:
      - nmap-ncat
      - bind-utils
    write_files:
      - path: /opt/fk-basedb-private/README.txt
        owner: root:root
        permissions: "0644"
        content: |
          FoggyKitchen same-region BaseDB Data Guard validation host
          Retrieve primary.private_ips, primary.fqdn and primary.pdb_service on the operator workstation.
          Check: nc -vz <db-private-ip> 1521
          DNS: dig <database-hostname>
          Optional: install Oracle Instant Client SQL*Plus, then connect to the
          PDB service reported in primary.pdb_service. Enter passwords interactively.
          TCP/22 is permitted from this subnet to the DB nodes. Standby PDBs are not application targets.
          A successful TCP check does not prove SQL authentication.
  EOT
  client_user_data         = base64encode(coalesce(try(local.client.cloud_init_override, null), local.default_client_user_data))
}
