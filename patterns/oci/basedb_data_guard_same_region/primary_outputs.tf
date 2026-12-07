output "primary" {
  value = {
    db_system_id           = module.basedb_primary.db_system_id
    database_id            = module.basedb_primary.database_id
    private_ips            = module.basedb_primary.private_ips
    fqdn                   = local.db_fqdn
    connection_strings     = module.basedb_primary.connection_strings
    pdb_connection_strings = module.basedb_primary.pdb_connection_strings
    # OCI pdb_default can be host:port/service or a bare service; keep the last segment.
    # Missing PDB metadata produces null rather than a guessed service name.
    pdb_service = try(regex("[^/]+$", module.basedb_primary.pdb_default_service), null)
  }
}
