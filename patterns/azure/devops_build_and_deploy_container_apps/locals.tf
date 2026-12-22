locals {
  config = yamldecode(templatefile(var.payload_file, var.payload_template_vars))
  cloud  = local.config.cloud
  devops = local.config.devops
  app    = local.config.container_apps
  tags   = merge(local.config.landing_zone.default_tags, { landing_zone = local.config.landing_zone.name })
}
