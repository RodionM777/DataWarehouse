#!/usr/bin/env python3
"""Removes all data from the data warehouse BookstoreDW (the tables, indexes and constraints stay).

Runs data_warehouse_cleaning/clean_data_warehouse_data.sql. Leftover temporary tables (temp_*) of an ETL run with --keep_temporary_tables are dropped as well.
Docker and the container with the warehouse must already be running; nothing is created or dropped.

    python etl_process_scripts/orchestration/00_clean_data_warehouse.py
"""
import argparse
import warnings
from logging import warning

from utils.utils import DW_DB, Server, add_connection_args, main_wrapper, step, EtlError, SQL_DIR

CLEANING = SQL_DIR / "clean_sources"


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    add_connection_args(ap)
    ap.add_argument('extras', nargs=argparse.REMAINDER)
    a, _ = ap.parse_known_args()

    def run():
        dw = Server(a.dw_container, a.sa_password)
        step(f"Cleaning the data warehouse ({a.dw_container}: {DW_DB})")
        dw.check()
        if dw.query(f"SELECT CASE WHEN DB_ID('{DW_DB}') IS NULL THEN 0 ELSE 1 END") != "1":
            warnings.warn(f"The database {DW_DB} does not exist - the warehouse must be created before the ETL.")
            return
        dw.run_file(CLEANING / "clean_data_warehouse_data.sql", DW_DB, show=True, title="remove the data from all tables")

    main_wrapper(run)


if __name__ == "__main__":
    main()
