"""Inspect the real child resources in OpenTofu's verbose, provider-mocked plan."""
import json
import sys
from pathlib import Path

events = (json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()
          if line.startswith("{"))
plans = {e["@testrun"]: e["test_plan"] for e in events if "test_plan" in e}
def managed(name):
    return [r for r in plans[name]["resource_changes"] if r["mode"] == "managed"]

shared = managed("shared_infrastructure")
resources = shared + [r for r in managed("hosted_pipeline") if ".module.pipeline." in r["address"]]
# An entirely new root resource must also be accounted for in the inventory.
assert {r["type"] for r in managed("hosted_pipeline")} <= {r["type"] for r in resources}

def one(kind):
    [resource] = [r for r in resources if r["type"] == kind]
    return resource["change"]["after"]

# Exact inventory also catches additional credential, vault, agent and network resources.
[arm_kind] = [r["type"] for r in resources if "service_endpoint_authentication_scheme" in r["change"]["after"]]
assert {r["type"] for r in resources} == {
    "azurerm_resource_group", "azurerm_log_analytics_workspace", "azurerm_container_registry",
    "azurerm_user_assigned_identity", "azurerm_container_app_environment", "azurerm_container_app",
    "azurerm_role_assignment", "azuread_application", "azuread_service_principal",
    "azuread_application_federated_identity_credential", "azuredevops_project", arm_kind,
    "azuredevops_serviceendpoint_github", "azuredevops_variable_group", "azuredevops_build_definition",
    "azuredevops_pipeline_authorization",
}
acr = one("azurerm_container_registry")
app = one("azurerm_container_app")
env = one("azurerm_container_app_environment")
identity = one("azurerm_user_assigned_identity")
sp = one("azuread_service_principal")
arm = one(arm_kind)
github = one("azuredevops_serviceendpoint_github")
group = one("azuredevops_variable_group")
pipeline = one("azuredevops_build_definition")
assert acr["sku"] == "Basic" and acr["public_network_access_enabled"] and not acr["admin_enabled"]
[profile] = env["workload_profile"]
assert profile["name"] == profile["workload_profile_type"] == "Consumption"
assert app["workload_profile_name"] == profile["name"]
assert app["template"][0]["min_replicas"] == 0 and app["template"][0]["max_replicas"] == 1
assert app["ingress"][0]["external_enabled"] and app["ingress"][0]["target_port"] == 80
assert app["registry"][0]["identity"] == identity["id"]
assert app["registry"][0]["server"] == acr["login_server"]
assert not app["secret"] and not group["key_vault"]
assert any(r["address"].endswith(".azurerm_container_app.pipeline[0]") for r in resources)
assert arm["service_endpoint_authentication_scheme"] == "WorkloadIdentityFederation"
fic = one("azuread_application_federated_identity_credential")
assert fic["issuer"] == arm["workload_identity_federation_issuer"]
assert fic["subject"] == arm["workload_identity_federation_subject"]
assert not group["allow_access"]
assert {v["name"] for v in group["variable"]} == {
    "environment", "acrName", "acrLoginServer", "resourceGroupName", "containerAppName", "applicationUrl",
}
assert all(not v["is_secret"] for v in group["variable"])
assert pipeline["features"][0]["skip_first_run"]
repo = pipeline["repository"][0]
assert (repo["repo_id"], repo["branch_name"], repo["yml_path"]) == (
    "foggykitchen/foggykitchen-hello-world", "master", "azure-pipelines-cicd.yml")
assert repo["service_connection_id"] == github["id"]
grants = [r["change"]["after"] for r in resources if r["type"] == "azuredevops_pipeline_authorization"]
assert len(grants) == 3
assert {(g["type"], str(g["resource_id"]), str(g["pipeline_id"])) for g in grants} == {
    (kind, str(resource["id"]), str(pipeline["id"]))
    for kind, resource in [("endpoint", {"id": "00000000-0000-0000-0000-000000000008"}),
                           ("endpoint", github), ("variablegroup", group)]
}
roles = [r["change"]["after"] for r in resources if r["type"] == "azurerm_role_assignment"]
assert len(roles) == 4 and len({sp["object_id"], identity["principal_id"]}) == 2
assert {(r["role_definition_name"], r["scope"], r["principal_id"]) for r in roles} == {
    ("AcrPush", acr["id"], sp["object_id"]), ("AcrPull", acr["id"], identity["principal_id"]),
    ("Contributor", app["id"], sp["object_id"]), ("Reader", one("azurerm_resource_group")["id"], sp["object_id"]),
}
print("PASS: public Consumption topology, pipeline-managed image, WIF, four scoped roles and three pipeline grants")
