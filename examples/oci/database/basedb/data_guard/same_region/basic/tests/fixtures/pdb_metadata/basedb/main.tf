# Model only the BaseDB v0.2.1 read-only output contract, with a known database
# ID so a plan can consume mocked metadata without a provisioning dependency.
terraform {
  required_providers { oci = { source = "oracle/oci", version = ">= 9.12.1, < 10.0.0" } }
}
data "oci_database_pluggable_databases" "this" { database_id = "mock-database" }
output "db_system_id" { value = "mock-db-system" }
output "database_id" { value = "mock-database" }
output "private_ips" { value = ["10.151.20.10"] }
output "connection_strings" { value = [] }
output "pdb_connection_strings" {
  value = tomap({ for pdb in data.oci_database_pluggable_databases.this.pluggable_databases : pdb.pdb_name => pdb.connection_strings })
}
output "pdb_default_service" {
  value = try(data.oci_database_pluggable_databases.this.pluggable_databases[0].connection_strings[0].pdb_default, null)
}
