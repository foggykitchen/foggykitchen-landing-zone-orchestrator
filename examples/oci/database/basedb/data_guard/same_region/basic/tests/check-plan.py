#!/usr/bin/env python3
"""Check real child resource wiring in verbose mocked plans, without printing values."""
import json
import pathlib
import sys


def require(condition, message):
    if not condition:
        raise ValueError(message)


def check(path):
    events = [json.loads(line) for line in path.read_text().splitlines()
              if line.startswith('{')]
    summaries = [e['test_summary'] for e in events if e.get('type') == 'test_summary']
    require(summaries and summaries[-1]['status'] == 'pass', 'All HCL tests must pass.')
    plans = {e['@testrun']: e['test_plan'] for e in events if e.get('type') == 'test_plan'}
    for name in ['default_topology', 'single_ad_distinct_fd', 'primary_ad_override',
                 'cmk_full_pair', 'cleanup_enabled']:
        plan = plans[name]
        resources = plan['resource_changes']

        def one(kind, address=''):
            matches = [r['change']['after'] for r in resources
                       if r['type'] == kind and address in r['address']]
            require(len(matches) == 1, f'{name}: expected one {kind} {address}.')
            return matches[0]

        primary = one('oci_database_db_system')
        standby = one('oci_database_data_guard_association')
        require(primary['database_edition'] == 'ENTERPRISE_EDITION', 'EE must reach PRIMARY.')
        require(standby['database_id'] == primary['db_home'][0]['database'][0]['id'],
                'STANDBY must use the created primary database.')
        require(standby['subnet_id'] == primary['subnet_id'] and
                standby['nsg_ids'] == primary['nsg_ids'], 'Both DB systems must share subnet/NSG.')
        require(standby['protection_mode'] == 'MAXIMUM_PERFORMANCE' and
                standby['transport_type'] == 'ASYNC' and
                standby['is_active_data_guard_enabled'] is False, 'Invalid Data Guard mode.')
        require(primary['availability_domain'] != standby['availability_domain'] or
                primary['fault_domains'] != standby['fault_domains'], 'Placement must separate AD/FD.')
        client = one('oci_core_instance')
        require(client['create_vnic_details'][0]['assign_public_ip'] in (False, 'false'),
                'Client must have no public IP.')
        require(not any(r['type'] in ['oci_core_internet_gateway', 'oci_core_drg',
                                     'oci_core_remote_peering_connection'] for r in resources),
                'No IGW or cross-region networking is allowed.')
        subnets = [r['change']['after'] for r in resources if r['type'] == 'oci_core_subnet']
        require(len(subnets) == 2 and all(s['prohibit_public_ip_on_vnic'] and
                s['prohibit_internet_ingress'] for s in subnets), 'Both subnets must be private.')
        session = one('oci_bastion_session')
        require(session['target_resource_details'][0]['target_resource_id'] == client['id'],
                'Bastion must target only the client.')

        def check_rules(module, expected):
            nsg_id = one('oci_core_network_security_group', f'.{module}.')['id']
            rules = [r['change']['after'] for r in resources
                     if r['type'] == 'oci_core_network_security_group_security_rule' and
                     f'.{module}.' in r['address']]
            actual = set()
            for rule in rules:
                direction = rule['direction']
                side = 'source' if direction == 'INGRESS' else 'destination'
                require(rule['network_security_group_id'] == nsg_id and not rule['stateless']
                        and rule[side + '_type'] == 'CIDR_BLOCK', 'Expected a stateful CIDR rule.')
                if rule['protocol'] == '6':
                    port = rule['tcp_options'][0]['destination_port_range'][0]
                    require(port['min'] == port['max'], 'Expected a single TCP port.')
                    service = port['min']
                else:
                    icmp = rule['icmp_options'][0]
                    require(rule['protocol'] == '1' and (icmp['type'], icmp['code']) == (3, 4),
                            'Expected ICMP fragmentation needed.')
                    service = 'PMTUD'
                actual.add((direction, rule[side], service))
            require(len(rules) == len(expected) and actual == expected,
                    f'{module}: rules differ from the reference topology.')

        db, client_net, any_ipv4 = '10.30.1.0/24', '10.30.0.0/24', '0.0.0.0/0'
        check_rules('db_nsg', {('INGRESS', client_net, 22), ('INGRESS', client_net, 1521),
                               ('INGRESS', db, 1521), ('EGRESS', db, 1521),
                               ('EGRESS', any_ipv4, 443), ('INGRESS', any_ipv4, 'PMTUD')})
        check_rules('client_nsg', {('INGRESS', client_net, 22), ('EGRESS', db, 22),
                                   ('EGRESS', db, 1521), ('EGRESS', any_ipv4, 443),
                                   ('INGRESS', any_ipv4, 'PMTUD')})

        config = plan['configuration']['root_module']
        if 'landing_zone' in config.get('module_calls', {}):
            config = config['module_calls']['landing_zone']['module']
        expressions = config['module_calls']['basedb_standby']['expressions']
        require(not {'kms_key_id', 'vault_id', 'kms_key_version_id', 'ssh_public_keys',
                     'database_name', 'database_version'} & expressions.keys(),
                'PRIMARY-only inputs must never be passed to STANDBY.')
        if name == 'cmk_full_pair':
            database = primary['db_home'][0]['database'][0]
            require(database['kms_key_id'] == 'ocid1.key.oc1.eu-frankfurt-1.mock' and
                    database['vault_id'] == 'ocid1.vault.oc1.eu-frankfurt-1.mock' and
                    database['kms_key_version_id'] == 'ocid1.keyversion.oc1.eu-frankfurt-1.mock',
                    'The complete CMK configuration must reach PRIMARY.')
        cleanup = one('terraform_data', '.standby_cleanup[')['input']
        require(cleanup['enabled'] == (name == 'cleanup_enabled') and
                cleanup['region'] == 'eu-frankfurt-1' and
                cleanup['db_system_id'] == standby['peer_db_system_id'], 'Invalid cleanup metadata wiring.')
        if name == 'cleanup_enabled':
            require(cleanup['profile'] == 'DG_TEST', 'OCI CLI profile must reach the cleanup hook.')
        print(f'{name}: planned topology, NSGs, placement, CMK and cleanup wiring PASS')


if __name__ == '__main__':
    check(pathlib.Path(sys.argv[1]))
