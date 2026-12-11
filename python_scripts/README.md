# Laundry Data ETL

## Initial conditions

| Item | What you need | Why |
|------|---------------|-----|
| **Docker** | `docker‑compose` must be running | Provides the warehouse (`mssql-db`) container. |
| **Data files** | Raw CSV/Excel files in `LaundryData/output` (e.g. `ingredients.csv`) | Source data that will be loaded into the source database. |
| **Python environment** | Python 3.12.0> + `virtualenv` | The orchestration scripts are written in Python. No other package manager is used. |

> The repository already contains a ready‑to‑use `docker‑compose.yml`.  
> Running `docker‑compose up -d` starts the containers.


> All SQL scripts live under `sql_scripts`.  
> All Python scripts live under `python_scripts`.  
> The ETL orchestrator (`02_ETL.py`) picks the scripts to run based on the command‑line arguments.

## 0. Initial Full Setup (T1)

```bash
cd python_scripts
python main.py --without-partitions --create T1
```

## 1. Cleaning the data warehouse

The warehouse starts out empty.  
Run the following to wipe all data (but keep the schema, constraints, indexes and partitions):

```bash
cd python_scripts
python main.py --include 00
```

The script executes `00_clean_data_warehouse.py` -> `clean_data_warehouse_data.sql` which deletes rows from all tables and resets identity columns.

## 2. Loading the source database

The source database contains the raw transactional data.  
Populate it with the CSV/Excel dumps stored in `LaundryData/output`:

```bash
cd python_scripts
python main.py --include 01 -- T1
python main.py --include 01 -- T2
```

If you need to recreate the database, add the `--create` flag:

```bash
cd python_scripts
python main.py --include 01 --create T2
```


> The files must match the names of the dump files in `LaundryData/output`.

## 3. Cleaning the source database

If you need to start from a pristine source database, run:

```bash
cd python_scripts
python orchestration/01_clean_data_sources.py
```


This executes `clean_data_sources_data.sql` which removes all rows from the source database tables.

## 4. Running the ETL

The main ETL orchestration is performed by `02_ETL.py`.  
It reads the data from the source database, processes the raw files, and loads all dimension and fact tables into the warehouse.

```bash
cd python_scripts
python main.py --include 02
```


> `--ceo FILE.xlsx` loads the workbook (see `LaundryData/output/FILE.xlsx`).  
> The default is the `ceo_excel.xlsx`

### Available command‑line options

| Option | Meaning | Default |
|--------|---------|---------|
| `--ceo FILE` | Which workbook to use (`LaundryData/output/FILE`) | highest available |
| `--steps A B C` | Run only the specified steps or groups in the given order | all |
| `--skip A B` | Omit the specified steps or groups | none |
| `--keep_temporary_tables` | Do **not** drop `temp_*` tables after the ETL | false |
| `--list-steps` | Print all available steps and exit | false |
| `--dw-container NAME` | Docker container name of the warehouse (default `mssql-db`) | `mssql-db` |
| `--source-container NAME` | Docker container name of the source database (default `mssql-source-db`) | `mssql-source-db` |

> **Groups** that can be used with `--steps` or `--skip` are: `extract`, `dimensions`, `facts`, `flat`, `cleanup`.

#### Examples

```bash
cd python_scripts
# Full run with the newest workbook
python main.py --with-partitions --create T1

# Append new records from T2
python main.py --exclude 00 T2

# Inspect temporary tables
python main.py T2 --keep_temporary_tables
```


## 5. Temporary tables

All temporary staging tables are created in the warehouse and start with `temp_`.  
They are automatically dropped in the `delete_temporary_tables.sql` script (the final ETL step) unless `--keep_temporary_tables` is set.

| Table | Created by | Used by | Dropped by |
|-------|------------|---------|------------|
| `temp_LaundryLocation`, `temp_MachineSpec`,  | `create_load_temporary_tables_from_data_sources.sql` | Dimension loaders | `delete_temporary_tables.sql` |
| `temp_Xlsx*`,  | `create_load_temporary_tables_from_data_sources.sql` | – | same script |

## 6. SQL script collections

The `sql_scripts` directory is organized by purpose:

- **clean_sources/** – scripts that clean the source database.
- **etl/** – the core ETL scripts executed by `02_ETL.py`.
- **load_data_sources/** – scripts that create and populate the source database.
- **with_partitions/** and **without_partitions/** – optional scripts for partitioned warehouse deployments.

| Script                                             | What it does                                                    |
|----------------------------------------------------|-----------------------------------------------------------------|
| create_load_temporary_tables_from_data_sources.sql | CEO xlsx -> temporary tables temp_*                             |
| disable_constraints.sql                            | disable constraints / nonclustered indexes of the dimensions    |
| disable_nonclustered_indexes.sql                   | disable constraints / nonclustered indexes of the dimensions    |
| create_load_date_dimension.sql                     | create and load data to dimension DATE                          |
| create_load_time_dimension.sql                     | create and load data to dimension TIME                          |
| load_ingredient_dimension.sql                      | load data to dimension INGREDIENT                               |
| load_location_dimension.sql                        | load data to dimension LOCATION                                 |
| load_machine_dimension.sql                         | load data to dimension MACHINE                                  |
| load_person_dimension.sql                          | load data to dimension PERSON accounting for SDL2               |
| enable_constraints_dimensions.sql                  | enable and validate the constraints of the dimensions           |
| enable_nonclustered_indexes_dimensions.sql         | disable constraints / nonclustered indexes of the dimensions    |
| disable_foreign_keys.sql                           | disable foreign keys of the fact table                          |
| load_uage_fact.sql                                 | load data to fact USAGE accounting for SDL2                     |
| create_clustered_columnstore_index_facts           | create or reorganize the fact column store index                |
| enable_foreign_keys.sql                            | enable foreign keys of the fact table                           |
| enable_constraints_fact.sql                        | enable and validate the constraints of the facts                |
| enable_nonclustered_indexes_fact.sql               | disable constraints / nonclustered indexes of the facts         |
| load_flat_table.sql                                | load data to the physical FLAT_TABLE from star schema flat view |
| delete_temporary_tables.sql                        | drop the remaining temporary tables temp_*                      |
