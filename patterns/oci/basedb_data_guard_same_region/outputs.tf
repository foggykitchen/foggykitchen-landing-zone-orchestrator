output "bastion" {
  value = {
    bastion_id          = module.bastion.bastion_id
    session_id          = module.bastion.session_id
    session_ssh_command = module.bastion.session_ssh_command
  }
}
output "client_host" {
  value = {
    instance_id = module.client_host.instance_id
    private_ip  = module.client_host.instance_private_ip
  }
}
output "network" {
  value = {
    vcn_id           = module.vcn.vcn_id
    db_nsg_id        = module.db_nsg.nsg_id
    client_nsg_id    = module.client_nsg.nsg_id
    client_subnet_id = module.vcn.subnet_ids["client_private"]
    db_subnet_id     = module.vcn.subnet_ids["db_private"]
    cidrs            = { vcn = local.vcn_cidr, client = local.client_subnet_cidr, db = local.db_subnet_cidr }
  }
}
