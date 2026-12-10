#!/usr/bin/env python3
"""ETL: BillMaster (mssql-source-db) + CEO xlsx workbook + locations.csv  ->  data warehouse BookstoreDW (mssql-db).

Assumptions: docker is running with both containers, the databases BillMaster and BookstoreDW (tables) already exist and BillMaster
holds data (01_load_data_into_data_sources.py). There is no intermediate database: BillMaster is read directly through a linked
server, the xlsx / csv files are loaded into temporary tables (names start with "temp_") in BookstoreDW, which are dropped at the end.

The default pipeline (run `--list-steps` to see it with the files):
    extract       the linked server to BillMaster + the temporary tables with the CEO workbook (xlsx, converted in the SQL script) and locations.csv
    dimensions    disable constraints/indexes -> TIME, DATE, JUNK (only when missing) -> AUTHOR, BOOKSTORE, SELLER, BOOK
                  -> clustered indexes -> nonclustered indexes -> foreign keys -> enable constraints
    facts         disable constraints/indexes -> AUTHORSHIP, BOOK_SALE -> clustered columnstore index -> nonclustered indexes
                  -> foreign keys -> enable constraints
    flat          physical dbo.FLAT_TABLE rebuilt from the view dbo.FlatTable (the view itself is created by dw_creation_scripts/, not by the ETL)
    cleanup       drops the temporary tables (skipped with --keep_temporary_tables)

The loaded warehouse is checked by a separate script: 03_verify.py.

Examples:
    python etl_process_scripts/orchestration/02_etl.py                                   # everything, all data, last CEO export
    python etl_process_scripts/orchestration/02_etl.py --from 2011-01-01 --to 2012-12-31 --ceo 1
    python etl_process_scripts/orchestration/02_etl.py --ceo 2 --from 2013-01-01          # a later period with the newer CEO workbook (SCD2)
    python etl_process_scripts/orchestration/02_etl.py --steps extract dimensions         # only up to the dimensions
    python etl_process_scripts/orchestration/02_etl.py --steps link_source extract load_bookstore load_seller   # custom steps, run in this order
    python etl_process_scripts/orchestration/02_etl.py --skip flat
    python etl_process_scripts/orchestration/02_etl.py --keep_temporary_tables           # leave the temp_ tables in BookstoreDW for inspection
"""
import argparse
import re
import sys
from datetime import date

from utils.utils import (EtlError, ETL_DIR, ROOT, DW_DB, Server, add_connection_args, main_wrapper, step)

E = ROOT / "sql_scripts" / "etl"
SOURCES = ROOT / "output"

# name: (file, database, group, title, shows the output)
STEPS = {
    # Extract data from BillMaster and load temporary tables
    "extract": ("create_load_temporary_tables_from_data_sources.sql", DW_DB, "extract", "CEO xlsx -> temporary tables temp_*", True),
    # Disable constraints/indexes for dimensions before loading
    "disable_dimensions": ("disable_constraints.sql", DW_DB, "dimensions", "disable constraints / nonclustered indexes of the dimensions", False),
    # Load dimension tables
    "load_date": ("create_load_date_dimension.sql", DW_DB, "dimensions", "dimension DATE", True),
    "load_time": ("create_load_time_dimension.sql", DW_DB, "dimensions", "dimension TIME", True),
    "load_ingredient": ("load_ingredient_dimension.sql", DW_DB, "dimensions", "dimension INGREDIENT", True),
    "load_location": ("load_location_dimension.sql", DW_DB, "dimensions", "dimension LOCATION", True),
    "load_machine": ("load_machine_dimension.sql", DW_DB, "dimensions", "dimension MACHINE", True),
    "load_person": ("load_person_dimension.sql", DW_DB, "dimensions", "dimension PERSON", True),
    # Enable constraints/indexes for dimensions after loading
    "enable_dimensions": ("enable_constraints.sql", DW_DB, "dimensions", "enable and validate the constraints of the dimensions", False),
    # Load fact tables
    "load_usage": ("load_uage_fact.sql", DW_DB, "facts", "fact USAGE", True),
    # Load the flat view into physical table
    "flat_table": ("load_flat_table.sql", DW_DB, "flat", "physical FLAT_TABLE", True),
    # Drop temporary tables
    "delete_temporary": ("delete_temporary_tables.sql", DW_DB, "cleanup", "drop the temporary tables temp_*", True),
}
GROUPS = ["extract", "dimensions", "facts", "flat", "cleanup"]


def expand(tokens):
    """Group names expand to their steps (in the default order); step names stay where they are."""
    out = []
    for t in tokens:
        if t in GROUPS:
            out += [n for n, s in STEPS.items() if s[2] == t]
        elif t in STEPS:
            out.append(t)
        else:
            raise EtlError(f"Unknown step or group '{t}'. Use --list-steps.")
    return out


def parse_date(text):
    try:
        return date.fromisoformat(text)
    except ValueError:
        raise argparse.ArgumentTypeError(f"'{text}' is not a date (use yyyy-mm-dd)")


def available_ceo():
    """Numbers N of the CEO workbooks data sources/N.CEOs.xlsx (they are read and converted by the extract script itself)."""
    return sorted(p.name for p in SOURCES.glob("*.xlsx"))


def list_steps():
    print(f"{'step':32} {'group':11} {'file (etl)':58} description")
    for n, (f, db, g, title, _) in STEPS.items():
        print(f"{n:32} {g:11} {f:58} {title}")
    print("\nGroups: " + ", ".join(GROUPS))


class Etl:
    def __init__(self, a):
        self.a = a
        self.dw = Server(a.dw_container, a.sa_password)

    # ---- reference dimensions: only when they are not complete yet (read from BillMaster through the linked server)
    def period_bills(self):
        return (f"(SELECT Place, IssueDate, PaymentDate FROM BILLSRC.BillMaster.dbo.Bill "
                f"WHERE CAST(IssueDate AS DATE) BETWEEN '{self.a.date_from}' AND '{self.a.date_to}')")

    def reference_present(self, name):
        q = self.dw.query
        if q("SELECT COUNT(*) FROM sys.servers WHERE name = N'BILLSRC'") != "1":
            return False                      # the script itself stops with a message telling to run link_source
        bills = self.period_bills()
        if name == "time":
            return q("SELECT COUNT(*) FROM dbo.[TIME]", DW_DB) == "24"
        if name == "date":
            r = q("SELECT ISNULL(CAST(DATEDIFF(DAY, DATEFROMPARTS(MIN(YEAR(IssueDate)),1,1), DATEFROMPARTS(MAX(YEAR(PaymentDate)),12,31)) + 1 AS VARCHAR(10)), '0') "
                  "+ ',' + CAST((SELECT COUNT(*) FROM dbo.[DATE] d WHERE d.[Date] BETWEEN DATEFROMPARTS(MIN(YEAR(IssueDate)),1,1) AND DATEFROMPARTS(MAX(YEAR(PaymentDate)),12,31)) AS VARCHAR(10)) "
                  f"FROM {bills} b", DW_DB)
            need, have = (int(x) for x in r.split(","))
            return need == have
        return False

    def run_step(self, name):
        f, db, group, title, show = STEPS[name]
        a = self.a
        if name in ("time", "date") and not a.force_reference and name != "extract":
            if self.reference_present(name):
                print(f"  --  {title}: already complete, skipped (use --force-reference to run it anyway)")
                return
        # every script gets the same variables (a script uses only the ones it needs)
        variables = {"FromDate": a.date_from, "ToDate": a.date_to, "CeoPart": a.ceo, "SourceDir": "/mssql-files",
                     "KeepTemporary": 1 if a.keep_temporary_tables else 0,
                     "SourceUser": "sa", "SourcePassword": a.sa_password}
        self.dw.run_file(E / f, db, variables, show=show, title=f"{title}  [{f}]")

    def run(self):
        a = self.a
        steps = expand(a.steps) if a.steps else list(STEPS)
        if a.keep_temporary_tables and not a.steps:
            steps = [s for s in steps if s != "delete_temporary"]      # the temporary tables stay (an explicit --steps list is obeyed)
        skip = set(expand(a.skip or []))
        steps = [s for s in steps if s not in skip]
        if not steps:
            raise EtlError("No steps to run.")
        if a.date_from > a.date_to:
            raise EtlError("--from is later than --to")
        ceo = available_ceo()
        a.ceo = ceo[-1]

        step(f"ETL -> {DW_DB} ({a.dw_container})   steps: {', '.join(steps)}")
        print(f"  period {a.date_from} .. {a.date_to},  CEO workbook {a.ceo}")
        self.dw.check()
        if self.dw.query(f"SELECT CASE WHEN DB_ID('{DW_DB}') IS NULL THEN 0 ELSE 1 END") != "1":
            raise EtlError(f"The database {DW_DB} does not exist - the warehouse must be created before the ETL.")

        current_group = None
        for s in steps:
            g = STEPS[s][2]
            if g != current_group:
                step(g)
                current_group = g
            self.run_step(s)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--from", dest="date_from", type=parse_date, default=date(1900, 1, 1), help="extract bills issued from this date (yyyy-mm-dd)")
    ap.add_argument("--to", dest="date_to", type=parse_date, default=date(9999, 12, 31), help="extract bills issued up to this date (inclusive)")
    ap.add_argument("--steps", nargs="+", metavar="STEP", help="run only these steps / groups, in the given order (default: all, in the default order)")
    ap.add_argument("--skip", nargs="+", metavar="STEP", help="steps / groups left out")
    ap.add_argument("--keep_temporary_tables", "--keep-temporary-tables", dest="keep_temporary_tables", action="store_true",
                    help="do not drop the temporary tables temp_* of BookstoreDW after the ETL (for inspection)")
    ap.add_argument("--force-reference", action="store_true", help="run TIME / DATE / JUNK even if they are complete")
    ap.add_argument("--list-steps", action="store_true", help="print the steps and exit")
    add_connection_args(ap)
    ap.add_argument('extras', nargs=argparse.REMAINDER)
    a, _ = ap.parse_known_args()
    if a.list_steps:
        list_steps()
        return
    main_wrapper(Etl(a).run)


if __name__ == "__main__":
    main()
