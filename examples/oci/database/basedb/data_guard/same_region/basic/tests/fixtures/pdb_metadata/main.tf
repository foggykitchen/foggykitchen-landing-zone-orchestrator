terraform {
  required_providers { oci = { source = "oracle/oci", version = ">= 9.12.1, < 10.0.0" } }
}
locals { db_fqdn = "host.example" }
module "basedb_primary" { source = "./basedb" }
