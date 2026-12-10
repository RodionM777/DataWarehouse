#!/usr/bin/env python3
"""Loads dumps of the sales system into the EXISTING source database BillMaster (container mssql-source-db).

You choose WHAT is loaded by typing the full names of the files from "data sources/" - nothing else is selectable:

    python etl_process_scripts/orchestration/01_load_data_into_data_sources.py 1.BillMaster.sql
    python etl_process_scripts/orchestration/01_load_data_into_data_sources.py 1.BillMaster.sql 2.BillMaster.sql

The files are loaded in the order given, each one in a single transaction by load_data_into_datasources/load_database_billmaster.sql
(the file is executed as it is, straight from the mounted folder; nothing is generated). The database BillMaster (tables only) must
already exist. A file that fails (e.g. it is loaded twice) is rolled back completely.
"""
import argparse

from utils.utils import EtlError, ETL_DIR, ROOT, Server, add_connection_args, main_wrapper, step, SOURCE_DB, SQL_DIR

SOURCES = ROOT / "output"
SOURCES_SQL = SQL_DIR / "load_data_sources"

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("snapshot", metavar="SNAPSHOT", help="snapshot of data to load")
    ap.add_argument("--create", action="store_true", help="whether or not to create the database", default=False)
    add_connection_args(ap)
    ap.add_argument('extras', nargs=argparse.REMAINDER)
    a, _ = ap.parse_known_args()

    def run():
        if not a.snapshot.startswith("T"):
            raise EtlError(f"'{a.snapshot}' is not a valid snapshot dump in {SOURCES} (type the snapshot name as 'T0')")
        server = Server(a.dw_container, a.sa_password)
        step(f"Data source BillMaster ({a.dw_container}): Snapshot: {a.snapshot}")
        server.check()
        if server.query(f"SELECT CASE WHEN DB_ID('{SOURCE_DB}') IS NULL THEN 0 ELSE 1 END") != "1" and not a.create:
            raise EtlError(f"The database {SOURCE_DB} does not exist in the source container "
                           "(create it first with 'load_data_sources/create_operational_database.sql') or (rerun with --create).")
        # sql = ETL_DIR / "load_data_into_datasources" / "load_database_billmaster.sql"
        if a.create:
            server.run_file(SOURCES_SQL / "create_operational_database.sql", "master", {"snapshot": a.snapshot}, show=True, title=f"load {a.snapshot}")

        server.run_file(SOURCES_SQL / "load_operational_database.sql", SOURCE_DB, {"snapshot": a.snapshot}, show=True, title=f"load {a.snapshot}")

    main_wrapper(run)


if __name__ == "__main__":
    main()
