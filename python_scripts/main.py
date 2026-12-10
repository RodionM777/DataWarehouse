# main.py
#!/usr/bin/env python3
"""
Orchestrator – runs the ETL pipeline in the desired configuration.
"""

import argparse
import importlib
import subprocess
import sys
from pathlib import Path
from orchestration.utils.utils import SQL_DIR, Server, add_connection_args, DW_DB, ETL_DIR


def run(script_name):
    """Dynamically import and execute the script's `main()` function."""
    mod = importlib.import_module(script_name)
    mod.main()

def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument(
        "--with-partitions",
        action="store_true",
        help="Create the DW using the partitioned SQL scripts."
    )
    ap.add_argument(
        "--without-partitions",
        action="store_true",
        help="Create the DW using the non‑partitioned SQL scripts."
    )
    ap.add_argument(
        "--include",
        action="append",
        nargs="+",
        metavar="STEP",
        help="Steps to run (e.g., 00 01). Can be specified multiple times."
    )
    ap.add_argument(
        "--exclude",
        action="append",
        nargs="+",
        metavar="STEP",
        help="Steps to skip. Exclusive to --include."
    )
    add_connection_args(ap)
    ap.add_argument('extras', nargs=argparse.REMAINDER)
    args, unknown_args = ap.parse_known_args()

    # Validate mutually exclusive options
    if args.with_partitions and args.without_partitions:
        sys.exit("Specify only one of --with-partitions or --without-partitions")

    if args.include and args.exclude:
        sys.exit("Cannot use --include and --exclude together")

    # Flatten the lists of steps
    include = set()
    exclude = set()
    if args.include:
        for lst in args.include:
            include.update(lst)
    if args.exclude:
        for lst in args.exclude:
            exclude.update(lst)

    dw = Server(args.dw_container, args.sa_password)

    if args.with_partitions or args.without_partitions:
        creation_script_dir = SQL_DIR / (
            "with_partitions"
            if args.with_partitions
            else "without_partitions"
        )

        for i, file in enumerate(sorted(creation_script_dir.glob("*.sql"))):
            if "bulk" in file.name:
                continue
            db = "master" if i == 0 else DW_DB
            dw.run_file(creation_script_dir / file, db, {}, show=True, title=f"Creating DW [{creation_script_dir}]")

    for script in sorted((ETL_DIR / 'orchestration').glob("*.py")):
        if script.name[:2] in exclude:
            continue
        if include and script.name[:2] not in include:
            continue

        script_args = [
            "--dw-container", args.dw_container,
            "--sa-password", args.sa_password,
        ]

        # ------------------------------------------------------------------
        # 2b.  Run the script as a separate process
        # ------------------------------------------------------------------
        print(f"\n=== Running {script.name} ===")
        result = subprocess.run(
            [sys.executable, str(script), *script_args, *unknown_args, *args.extras],
            check=True,
            text=True,
            capture_output=False,
        )
        print(result.stdout)


if __name__ == "__main__":
    main()