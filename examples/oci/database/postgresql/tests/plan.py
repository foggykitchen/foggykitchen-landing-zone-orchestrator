"""Inspect mocked resource changes without logging any planned values."""
import json
from pathlib import Path


def require(condition, label):
    if not condition:
        raise ValueError(f"PostgreSQL plan check failed for {label}")


def check(log, count, reader):
    events = [json.loads(line) for line in Path(log).read_text().splitlines()
              if line.startswith("{")]
    require(any(e.get("test_summary", {}).get("status") == "pass" for e in events),
            "mock suite")
    plan, = [e["test_plan"] for e in events if e.get("@testrun") == "topology"
             and e["type"] == "test_plan"]
    changes = [r for r in plan["resource_changes"] if r["mode"] == "managed"]

    def resources(kind, module=""):
        return [r["change"]["after"] for r in changes
                if r["type"] == "oci_" + kind and module in r["address"]]

    db, = resources("psql_db_system")
    net, = db["network_details"]
    require(db["instance_count"] == count, "node count")
    # pg v0.2.0 omits the optional flag when disabled.
    require(net["is_reader_endpoint_enabled"] is (True if reader else None), "reader")
    credential, = db["credentials"]
    details, = credential["password_details"]
    # Optional+Computed password may contain generated mock metadata.
    require(details["password_type"] == "VAULT_SECRET" and
            details["secret_id"] == "ocid1.vaultsecret.oc1..mock" and
            details["secret_version"] == "2", "Vault wiring")

    vcn, = resources("core_vcn")
    vm, = resources("core_instance")
    nic, = vm["create_vnic_details"]
    require(not vcn["is_ipv6enabled"] and not resources("core_internet_gateway")
            and not resources("core_public_ip") and len(resources("core_nat_gateway")) == 1
            and len(resources("core_service_gateway")) == 1, "private IPv4 VCN")
    subnets = resources("core_subnet")
    require(len(subnets) == 3 and all(s["prohibit_public_ip_on_vnic"] and
                                      s["prohibit_internet_ingress"] for s in subnets)
            and net["subnet_id"] in [s["id"] for s in subnets]
            and str(nic["assign_public_ip"]).lower() == "false", "private endpoints")
    client, = resources("core_network_security_group", ".client_nsg.")
    database, = resources("core_network_security_group", ".db_nsg.")
    require(net["nsg_ids"] == [database["id"]] and nic["nsg_ids"] == [client["id"]],
            "NSG attachments")

    def rules(module):
        result = []
        for rule in resources("core_network_security_group_security_rule", module):
            port, = rule["tcp_options"][0]["destination_port_range"]
            key = "source" if rule["direction"] == "INGRESS" else "destination"
            require(rule["protocol"] == "6" and port["min"] == port["max"], "TCP port")
            result.append((key, rule[key + "_type"], rule[key], port["min"]))
        return sorted(result)

    require(rules(".db_nsg.") == [("source", "NETWORK_SECURITY_GROUP", client["id"], 5432)],
            "database NSG")
    require(rules(".client_nsg.") == [
        ("destination", "CIDR_BLOCK", "0.0.0.0/0", 443),
        ("destination", "CIDR_BLOCK", "10.0.2.0/24", 5432),
        ("source", "CIDR_BLOCK", "10.0.3.0/24", 22)], "client NSG")
    lists = resources("core_security_list")
    require(len(lists) == 2 and not any(s["ingress_security_rules"] for s in lists),
            "security list ingress")
    ssh, = [r for s in lists for r in s["egress_security_rules"]]
    tcp, = ssh["tcp_options"]
    require(ssh["protocol"] == "6" and ssh["destination"] == "10.0.1.0/24"
            and tcp["min"] == tcp["max"] == 22, "Bastion egress")
    print(f"PostgreSQL mock plan PASS ({len(changes)} managed resources)")
