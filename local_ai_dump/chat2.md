## Me
make it so the 02_ETL.py matches the project files

## AI Assistant

``` python
- E = ETL_DIR / "etl"
+ # The SQL scripts are located under sql_scripts/etl relative to the project root
+ E = ROOT / "sql_scripts" / "etl"

- # name: (file, database, group, title, shows the output)
- STEPS = {
-     "link_source":                      ("create_link_to_data_source.sql", "master", "extract", "linked server BILLSRC to the source database BillMaster", True),
-     "extract":                          ("create_load_temporary_tables_from_data_sources.sql", DW_DB, "extract", "CEO xlsx + locations.csv -> temporary tables temp_*", True),
-     "disable_dimensions":               ("disable_constraints_dimensions.sql", DW_DB, "dimensions", "disable constraints / nonclustered indexes of the dimensions", False),
-     "time":                             ("create_load_time_dimension.sql", DW_DB, "dimensions", "dimension TIME", True),
-     "date":                             ("create_load_date_dimension.sql", DW_DB, "dimensions", "dimension DATE", True),
-     "junk":                             ("create_load_junk_dimension.sql", DW_DB, "dimensions", "dimension JUNK", True),
-     "load_author":                      ("load_author_dimension.sql", DW_DB, "dimensions", "dimension AUTHOR", True),
-     "load_bookstore":                   ("load_bookstore_dimension.sql", DW_DB, "dimensions", "dimension BOOKSTORE (SCD2)", True),
-     "load_seller":                      ("load_seller_dimension.sql", DW_DB, "dimensions", "dimension SELLER (SCD2, hierarchy)", True),
-     "load_book":                        ("load_book_dimension.sql", DW_DB, "dimensions", "dimension BOOK (SCD2)", True),
-     "create_clustered_dimensions":      ("create_clustered_indexes_dimensions.sql", DW_DB, "dimensions", "clustered indexes (primary keys) of the dimensions", False),
-     "create_nonclustered_dimensions":   ("create_nonclustered_indexes_dimensions.sql", DW_DB, "dimensions", "nonclustered indexes of the dimensions", False),
-     "create_foreign_keys_dimensions":   ("create_foreign_keys_dimensions.sql", DW_DB, "dimensions", "foreign keys of the dimensions", False),
-     "enable_dimensions":                ("enable_constraints_dimensions.sql", DW_DB, "dimensions", "enable and validate the constraints of the dimensions", False),
-     "disable_facts":                    ("disable_constraints_facts.sql", DW_DB, "facts", "disable constraints / nonclustered indexes of the facts", False),
-     "load_authorship":                  ("load_authorship_fact.sql", DW_DB, "facts", "fact AUTHORSHIP", True),
-     "load_book_sale":                   ("load_book_sale_fact.sql", DW_DB, "facts", "fact BOOK_SALE", True),
-     "create_columnstore_facts":         ("create_clustered_columnstore_index_facts.sql", DW_DB, "facts", "clustered columnstore index of BOOK_SALE", False),
-     "create_nonclustered_facts":        ("create_nonclustered_indexes_facts.sql", DW_DB, "facts", "nonclustered indexes of the facts", False),
-     "create_foreign_keys_facts":        ("create_foreign_keys_facts.sql", DW_DB, "facts", "foreign keys of the facts", False),
-     "enable_facts":                     ("enable_constraints_facts.sql", DW_DB, "facts", "enable and validate the constraints of the facts", False),
-     "flat_table":                       ("load_flat_table.sql", DW_DB, "flat", "physical FLAT_TABLE", True),
-     "delete_temporary":                 ("delete_temporary_tables.sql", DW_DB, "cleanup", "drop the temporary tables temp_*", True),
- }
+ # name: (file, database, group, title, shows the output)
+ STEPS = {
+     # Extract data from BillMaster and load temporary tables
+     "extract": ("create_load_temporay_tables_form_data_sources.sql", DW_DB, "extract", "CEO xlsx + locations.csv -> temporary tables temp_*", True),
+     # Disable constraints/indexes for dimensions before loading
+     "disable_dimensions": ("disable_constraints.sql", DW_DB, "dimensions", "disable constraints / nonclustered indexes of the dimensions", False),
+     # Load dimension tables
+     "load_ingredient": ("load_ingredient_dimension.sql", DW_DB, "dimensions", "dimension INGREDIENT", True),
+     "load_location": ("load_location_dimension.sql", DW_DB, "dimensions", "dimension LOCATION", True),
+     "load_machine": ("load_machine_dimension.sql", DW_DB, "dimensions", "dimension MACHINE", True),
+     "load_person": ("load_person_dimension.sql", DW_DB, "dimensions", "dimension PERSON", True),
+     # Enable constraints/indexes for dimensions after loading
+     "enable_dimensions": ("enable_constraints.sql", DW_DB, "dimensions", "enable and validate the constraints of the dimensions", False),
+     # Load fact tables
+     "load_usage": ("load_uage_fact.sql", DW_DB, "facts", "fact USAGE", True),
+     # Load the flat view into physical table
+     "flat_table": ("load_flat_table.sql", DW_DB, "flat", "physical FLAT_TABLE", True),
+     # Drop temporary tables
+     "delete_temporary": ("delete_temporary_tables.sql", DW_DB, "cleanup", "drop the temporary tables temp_*", True),
+ }
```

