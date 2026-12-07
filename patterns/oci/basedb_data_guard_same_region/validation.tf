output "validation" {
  description = "Unexecuted hints. Run network and SQL checks on the client through Managed SSH; plans remain on the operator workstation."
  value = {
    primary_dns         = "nslookup ${local.db_fqdn}"
    primary_tcp         = "nc -zv -w 10 ${local.db_fqdn} 1521"
    sqlplus_start       = "sqlplus -L /nolog"
    primary_sql_connect = "CONNECT system@\"//${local.db_fqdn}:1521/<primary.pdb_service>\""
    database_role_sql   = "select database_role, open_mode from v$database;"
    redo_processes_sql  = "select process, status, thread#, sequence# from v$managed_standby order by process;"
    lag_sql             = "select name, value, unit, time_computed, datum_time from v$dataguard_stats where name in ('transport lag', 'apply lag');"
    standby_expected    = "PHYSICAL STANDBY / MOUNTED; use an authorized DBA CDB connection, never a PDB application service."
    negative_db_ssh     = "if nc -zv -w 5 ${local.db_fqdn} 22; then echo UNEXPECTED_ACCESS; else echo EXPECTED_DENIAL; fi"
    no_change_plan      = "tofu plan -detailed-exitcode # operator workstation; expect 0 after an approved deployment"
  }
}
