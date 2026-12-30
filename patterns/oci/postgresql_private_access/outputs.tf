output "postgresql_private_access" {
  value = {
    db_system_id         = module.pg.db_system_id
    primary_endpoint     = module.pg.primary_endpoint
    reader_endpoint      = module.pg.reader_endpoint
    ca_certificate       = module.pg.ca_certificate
    connection_hint      = module.pg.connection_hint
    system_role          = module.pg.system_role
    primary_instance_id  = module.pg.primary_instance_id
    replica_instance_ids = module.pg.replica_instance_ids
    instance_count       = local.instance_count
    bastion_id           = module.bastion.bastion_id
    session_id           = module.bastion.session_id
    session_ssh_command  = module.bastion.session_ssh_command
    client_id            = module.client_host.instance_id
  }
}
