module "landing_zone" {
  source              = "../../../../../patterns/azure/devops_build_and_deploy_container_apps"
  github_source_token = var.github_source_token
  payload_file        = "${path.module}/landing-zone.yaml"
  payload_template_vars = {
    organization_url  = var.organization_url
    subscription_id   = var.subscription_id
    subscription_name = var.subscription_name
    tenant_id         = var.tenant_id
  }
}
