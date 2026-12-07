output "primary" {
  value = module.landing_zone.primary
}
output "standby" {
  value = module.landing_zone.standby
}
output "data_guard" {
  value = module.landing_zone.data_guard
}
output "network" {
  value = module.landing_zone.network
}
output "bastion" {
  value = module.landing_zone.bastion
}
output "client_host" {
  value = module.landing_zone.client_host
}
output "validation" {
  value = module.landing_zone.validation
}
output "generated_admin_ssh_private_key_pem" {
  value     = try(tls_private_key.generated[0].private_key_pem, null)
  sensitive = true
}
