## Me
create readme based on this README.md but for the data and files provided 

## AI Assistant

Laundry Data ETL
This repository contains an end‑to‑end data pipeline that loads raw laundry‑related data into a relational data warehouse.
The process is fully automated through a small set of Python orchestration scripts that execute a series of T‑SQL scripts inside Docker containers.
NOTE – The pipeline is tailored to the data in the LaundryData folder. If you wish to run the ETL for another domain, the scripts and folder structure remain the same, but the data files and the database names must be adjusted.
Initial conditions
Item
What you need
Why
Docker
docker‑compose must be running
Provides the source database (e.g. mssql-source-db) and the warehouse (mssql-db) containers.
Data files
Raw CSV/Excel files in LaundryData/input (e.g. 1000‑fullnames.csv)
Source data that will be loaded into the source database.
Python environment
Python 3.14.10 + virtualenv
The orchestration scripts are written in Python. No other package manager is used.
The repository already contains a ready‑to‑use docker‑compose.yml. Running docker‑compose up -d starts the containers.
Folder layout``` 
LaundryData/
├── book/
├── cube/
├── generators/
├── input/                     # raw CSV/Excel files
├── neo4j/
├── python_scripts/
│   ├── orchestration/         # ETL orchestration
│   │   ├── 00_clean_data_warehouse.py
│   │   ├── 01_clean_data_sources.py
│   │   ├── 01_load_data_into_data_sources.py
│   │   ├── 02_ETL.py
│   │   ├── main.py
│   ├── utils/
│   │   └── utils.py
│   └── sql_scripts/
│       ├── clean_sources/
│       │   ├── clean_data_sources_data.sql
│       │   └── clean_data_warehouse_data.sql
│       ├── etl/
│       │   ├── create_load_date_dimension.sql
│       │   ├── create_load_time_dimension.sql
│       │   ├── create_load_temporary_tables_from_data_sources.sql
│       │   ├── delete_temporary_tables.sql
│       │   ├── enable_constraints.sql
│       │   ├── enable_nonclustered_indexes.sql
│       │   ├── enable_foreign_keys.sql
│       │   ├── disable_constraints.sql
│       │   ├── disable_nonclustered_indexes.sql
│       │   ├── disable_foreign_keys.sql
│       │   ├── load_ingredient_dimension.sql
│       │   ├── load_location_dimension.sql
│       │   ├── load_machine_dimension.sql
│       │   ├── load_person_dimension.sql
│       │   ├── load_uage_fact.sql
│       │   ├── load_flat_table.sql
│       │   └── … (other ETL scripts)
│       ├── load_data_sources/
│       │   ├── create_operational_database.sql
│       │   └── load_operational_database.sql
│       └── … (other script collections)
├── 1000-fullnames.csv
├── autogui_script.py
└── … (project artefacts)
```

All SQL scripts live under python_scripts/sql_scripts. The ETL orchestrator (02_ETL.py) picks the scripts to run based on the command‑line arguments.
1. Cleaning the data warehouse
The warehouse starts out empty.
Run the following to wipe all data (but keep the schema, constraints, indexes and partitions):``` powershell
python python_scripts/orchestration/00_clean_data_warehouse.py
```

The script executes clean_data_warehouse_data.sql which deletes rows from all tables and resets identity columns.
2. Loading the source database
The source database contains the raw transactional data.
Populate it with the CSV/Excel dumps stored in LaundryData/input:``` powershell
python python_scripts/orchestration/01_load_data_into_data_sources.py 1.BillMaster.sql 2.BillMaster.sql
```

The script can be invoked with any number of *.sql files – each file is executed in its own transaction.
If you need to recreate the database, add the --create flag:``` powershell
python python_scripts/orchestration/01_load_data_into_data_sources.py 1.BillMaster.sql --create
```

The files must match the names of the dump files in LaundryData/input.
3. Cleaning the source database
If you need to start from a pristine source database, run:``` powershell
python python_scripts/orchestration/01_clean_data_sources.py
```

This executes clean_data_sources_data.sql which removes all rows from the source database tables.
4. Running the ETL
The main ETL orchestration is performed by 02_ETL.py.
It reads the data from the source database, processes the raw files, and loads all dimension and fact tables into the warehouse.``` powershell
python python_scripts/orchestration/02_ETL.py --ceo 1
```

--ceo 1 loads the first version of the workbook (see LaundryData/input/*.xlsx). The default is the highest numbered workbook, which creates new SCD‑2 versions if it is newer.
Available command‑line options
Option
Meaning
Default
--from YYYY‑MM‑DD
Extract only bills issued after this date (inclusive)
1900‑01‑01
--to YYYY‑MM‑DD
Extract only bills issued before this date (inclusive)
9999‑12‑31
--ceo N
Which workbook to use (LaundryData/input/N.CEOs.xlsx)
highest available
--steps A B C
Run only the specified steps or groups in the given order
all
--skip A B
Omit the specified steps or groups
none
--keep_temporary_tables
Do not drop temp_* tables after the ETL
false
--list-steps
Print all available steps and exit
false
--dw-container NAME
Docker container name of the warehouse (default mssql-db)
mssql-db
--source-container NAME
Docker container name of the source database (default mssql-source-db)
mssql-source-db
Groups that can be used with --steps or --skip are: extract, dimensions, facts, flat, cleanup.
Examples``` powershell
# Full run with the newest workbook
python python_scripts/orchestration/02_ETL.py

# Only dimensions for 2022
python python_scripts/orchestration/02_ETL.py --from 2022‑01‑01 --to 2022‑12‑31 --steps dimensions

# Inspect temporary tables
python python_scripts/orchestration/02_ETL.py --keep_temporary_tables
```

5. Temporary tables
All temporary staging tables are created in the warehouse and start with temp_.
They are automatically dropped in the delete_temporary_tables.sql script (the final ETL step) unless --keep_temporary_tables is set.
Table
Created by
Used by
Dropped by
temp_CeoBookstore, temp_CeoEmployee, temp_CeoLocation
create_load_temporary_tables_from_data_sources.sql
Dimension loaders
delete_temporary_tables.sql
temp_SellerMap
load_seller_dimension.sql
load_uage_fact.sql
delete_temporary_tables.sql
temp_Xlsx*, temp_RawLocation
create_load_temporary_tables_from_data_sources.sql
–
same script
temp_BookstoreStore, temp_BookstoreDay, temp_BookstoreVersion
load_bookstore_dimension.sql
–
same script
temp_Seller* (Store, Pair, Cur, SP, StoreMgr, DM)
load_seller_dimension.sql
–
same script
6. SQL script collections
The sql_scripts directory is organized by purpose:
clean_sources/ – scripts that clean the source database.
etl/ – the core ETL scripts executed by 02_ETL.py.

load_data_sources/ – scripts that create and populate the source database.
with_partitions/ and without_partitions/ – optional scripts for partitioned warehouse deployments.
The scripts follow a naming convention that matches the step names used by the Python orchestrator (e.g. load_location_dimension.sql, load_uage_fact.sql).
7. Extending the pipeline
To add a new source file:
Drop the file in LaundryData/input/.
Add a corresponding entry in the load script (load_operational_database.sql) or modify it to load the new file.
Run the source loading step (01_load_data_into_data_sources.py).
If the file requires new dimension or fact logic, add a new SQL script under etl/ and extend STEPS in 02_ETL.py.
8. Troubleshooting
Problem
Likely cause
Fix
SQL Server container not reachable
Docker network issue
Restart containers (docker‑compose restart).
ETL fails with “database does not exist”
Warehouse not created
Run 00_clean_data_warehouse.py after creating the database.
Temporary tables remain after ETL
--keep_temporary_tables used
Remove the flag or run 00_clean_data_warehouse.py to drop them.
9. License & Credits
This repository is open source.
Feel free to adapt it to your own laundry data or any other domain – the structure and orchestration logic are generic.
 
