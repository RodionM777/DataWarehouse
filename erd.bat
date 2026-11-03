@echo off
set SQL_FILE=db.pgsql
if exist "%~1" ( set "SQL_FILE=%~1" )

python sql_parser.py %SQL_FILE%
rem call pssms.bat %SQL_FILE%
type %SQL_FILE%.dot | dot -Tsvg > %SQL_FILE%.svg
rem pandoc %SQL_FILE%.md -t docx -o %SQL_FILE%.docx
rem pandoc %SQL_FILE%.md -o %SQL_FILE%.tex
pandoc %SQL_FILE%.md -t pdf -o %SQL_FILE%.pdf --pdf-engine="xelatex"
REM --pdf-engine-opt="-quiet" 
echo files affected:
dir /B %SQL_FILE%.*