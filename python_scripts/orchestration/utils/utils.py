"""Helpers shared by the orchestration scripts (standard library only).

The scripts assume that Docker is already running with the containers from docker-compose.yml:
    mssql-db      SQL Server with the data warehouse BookstoreDW (the temporary tables temp_* of the ETL live there too)
    mssql-source-db  SQL Server with the source database BillMaster
Nothing here starts, stops or creates containers or databases of the warehouse / of the source.
sqlcmd runs INSIDE the containers; the etl_process_scripts folder and "data sources" are mounted there (see docker-compose.yml).
"""
import argparse
import os
import subprocess
import sys
import time
from pathlib import Path

ETL_DIR = Path(__file__).resolve().parent.parent.parent    # the folder with the etl scripts (parent of orchestration/)
ROOT = ETL_DIR.parent                                      # .../john-book
SQL_DIR = ROOT / "sql_scripts"
SQLCMD = "/opt/mssql-tools18/bin/sqlcmd"
DEFAULT_PASSWORD = os.environ.get("MSSQL_SA_PASSWORD", "P@ssw0rd!")

DW_CONTAINER = "mssql-db"
# SOURCE_CONTAINER = "mssql-source-db"
# SOURCE_HOST = "mssql-source-db"          # name of the source instance on the docker network (used by the linked server)
DW_DB = "Laundry"
SOURCE_DB = "Operational"


class EtlError(Exception):
    pass


def step(text):
    print(f"\n=== {text}", flush=True)


def add_connection_args(ap, source=False):
    ap.add_argument("--dw-container", default=DW_CONTAINER, help=f"container with the data warehouse (default {DW_CONTAINER})")
    # if source:
    #     ap.add_argument("--source-container", default=SOURCE_CONTAINER, help=f"container with BillMaster (default {SOURCE_CONTAINER})")
    ap.add_argument("--sa-password", default=DEFAULT_PASSWORD, help="password of the sa login (env MSSQL_SA_PASSWORD)")


def container_path(p) -> str:
    """Host path -> path inside the containers (docker-compose.yml: ./etl_process_scripts -> /dw_data/etl_process_scripts, ./data sources -> /dw_data/sources)."""
    rel = Path(p).resolve().relative_to(SQL_DIR).as_posix()
    if rel.startswith("etl/") or rel.startswith("clean_data_sources/"):
        return "/mssql-scripts/" + rel
    if rel.startswith("data sources/"):
        return "/dw_data/sources/" + rel[len("data sources/"):]
    raise EtlError(f"Path is outside the folders mounted into the containers: {p} {rel}")


class Server:
    """sqlcmd inside one container."""

    def __init__(self, container, password):
        self.container = container
        self.password = password
        self.log = "/tmp/etl_sqlcmd.log"

    def _docker(self, *args):
        print(*args)
        try:
            return subprocess.run(["docker", *args], capture_output=True, text=True, encoding="utf-8", errors="replace")
        except FileNotFoundError:
            raise EtlError("The docker command was not found.")

    def check(self):
        r = self._docker("exec", self.container, SQLCMD, "-S", "localhost", "-U", "sa", "-P", self.password, "-C", "-b", "-Q", "SELECT 1")
        if r.returncode != 0:
            raise EtlError(f"Cannot reach SQL Server in container '{self.container}' (is docker running and the container up?)\n"
                           f"{r.stdout}{r.stderr}".strip())

    def run_file(self, file, database="master", variables=None, show=False, title=None):
        """Runs one .sql file (sqlcmd -I: QUOTED_IDENTIFIER ON, -b: stop at the first error)."""
        label = title or Path(file).name
        t0 = time.time()
        cmd = ["exec", self.container, SQLCMD, "-S", "localhost", "-U", "sa", "-P", self.password, "-C", "-b", "-I",
               "-d", database, "-i", container_path(file), "-W", "-o", self.log]
        for k, v in (variables or {}).items():
            cmd += ["-v", f"{k}={v}"]
        rc = self._docker(*cmd).returncode
        out_lines = self._docker("exec", self.container, "cat", self.log).stdout.splitlines()
        from pprint import pprint
        pprint(out_lines)
        out = [l for l in out_lines if l.strip() and not l.startswith("Changed database context") and "affected)" not in l]
        if rc != 0:
            print("\n".join(out[-40:]))
            raise EtlError(f"sqlcmd failed (exit code {rc}) while running: {label}")
        print(f"  ok  {label}  ({time.time() - t0:.1f}s)", flush=True)
        if show:
            for l in out:
                print("      " + l)
        return out

    def query(self, q, database="master") -> str:
        r = self._docker("exec", self.container, SQLCMD, "-S", "localhost", "-U", "sa", "-P", self.password,
                         "-C", "-b", "-I", "-d", database, "-h", "-1", "-W", "-Q", f"SET NOCOUNT ON; {q}")
        if r.returncode != 0:
            raise EtlError(f"Query failed: {q}\n{r.stdout}{r.stderr}")
        return r.stdout.strip()


def main_wrapper(fn):
    t0 = time.time()
    try:
        fn()
    except EtlError as e:
        sys.exit(f"\nERROR: {e}")
    print(f"\nDone ({time.time() - t0:.0f}s)")
