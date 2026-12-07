output "standby" {
  description = "Standby connection and pre-destroy inventory; cleanup_enabled reflects configuration and must be applied to arm/disarm the state-backed hook."
  value = {
    db_system_id_for_cleanup = module.basedb_standby.standby_db_system_id
    region                   = module.basedb_standby.standby_region_hint
    cleanup_enabled          = local.standby_cleanup.enabled
    db_system_id             = module.basedb_standby.db_system_id
    database_id              = module.basedb_standby.database_id
    private_ips              = module.basedb_standby.private_ips
    connection_strings       = module.basedb_standby.connection_strings
    data_guard_role          = module.basedb_standby.data_guard_role
    # Physical standby is MOUNTED: PDB metadata is informational, not an application connection target.
    pdb_connection_strings = module.basedb_standby.pdb_connection_strings
  }
}
output "data_guard" {
  value = {
    association_id      = module.basedb_standby.data_guard_association_id
    peer_association_id = module.basedb_standby.peer_data_guard_association_id
    protection_mode     = local.protection_mode
    transport_type      = local.transport_type
  }
}
