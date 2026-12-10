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

from utils.utils import EtlError, ETL_DIR, ROOT, SOURCE_CONTAINER, Server, add_connection_args, main_wrapper, step

SOURCES = ROOT / "data sources"


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("files", nargs="+", metavar="FILE", help="full name of a file in 'data sources' to load, e.g. 1.BillMaster.sql")
    add_connection_args(ap, source=True)
    a = ap.parse_args()

    def run():
        for name in a.files:
            f = SOURCES / name
            if f.name != name or not name.lower().endswith(".billmaster.sql") or not f.is_file():
                raise EtlError(f"'{name}' is not a BillMaster dump in {SOURCES} (type the full file name, e.g. 1.BillMaster.sql)")
        server = Server(a.source_container, a.sa_password)
        step(f"Data source BillMaster ({a.source_container}): {', '.join(a.files)}")
        server.check()
        if server.query("SELECT CASE WHEN DB_ID('BillMaster') IS NULL THEN 0 ELSE 1 END") != "1":
            raise EtlError("The database BillMaster does not exist in the source container "
                           "(create it first with 'data sources/BillMaster-schema.sql').")
        sql = ETL_DIR / "load_data_into_datasources" / "load_database_billmaster.sql"
        for name in a.files:
            server.run_file(sql, "BillMaster", {"SourceFile": f"/dw_data/sources/{name}"}, show=True, title=f"load {name}")

    main_wrapper(run)


if __name__ == "__main__":
    main()
