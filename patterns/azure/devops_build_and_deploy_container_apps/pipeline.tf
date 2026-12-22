module "pipeline" {
  source = "git::https://github.com/foggykitchen/terraform-az-fk-devops-pipeline.git?ref=v0.2.0"

  project_id            = module.devops.project_id
  pipeline_name         = local.devops.pipeline.name
  service_connection_id = module.devops.service_connection_id
  repository = {
    id                    = local.devops.github.repository
    branch_name           = local.devops.github.branch
    service_connection_id = module.devops.github_service_connection_ids["hello_world"]
  }
  yaml_path          = local.devops.pipeline.yaml_path
  variable_group_ids = module.devops.variable_group_ids

  depends_on = [module.pipeline_push, module.pipeline_deploy, module.pipeline_read]
}
