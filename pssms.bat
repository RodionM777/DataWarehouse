@echo off
set SQL_FILE=db.pgsql
if exist "%~1" ( set "SQL_FILE=%~1" )

python psql_to_ssms.py %SQL_FILE%