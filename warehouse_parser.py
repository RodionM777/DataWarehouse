import sys
import re
from functools import partial

def main(args=None):
    _, filename, *_ = args

    with open(filename, "r", encoding="utf-8") as f:
        lines = [line.strip() for line in f]

    output_spec = open(filename + ".md", "w", encoding="utf-8")
    output_check = open(filename + "-check.md", "w", encoding="utf-8")
    fprint_spec = partial(print, file=output_spec, end="")
    fprint_check = partial(print, file=output_check, end="")

    type_cast = {
        'decimal': 'numeric',
        'float': 'numeric',
        'bigint': 'numeric',
        'int': 'numeric',
        'bit': 'boolean',
    }

    while True:
        # Skip Lines Until `create table`
        while lines and not lines[0].startswith("create table"):
            _ = lines.pop(0)

        if not lines:
            break

        create_table, table_type, table_desc = lines.pop(0).split(' -- ')
        match = re.search(r'^create table "(.+)"', create_table.lower())
        print(match)
        assert match is not None
        table_name ,= match.groups()

        fprint_spec(f"### {table_name.upper()} {table_type.title()}\n")
        fprint_spec(f"*{table_desc}*\n")
        fprint_check(f"### {table_name.upper()}\n")

        if lines[0].startswith("("):
            _, lines.pop(0)

        while lines and not lines[0].startswith("primary key") and not lines[0].startswith("constraint"):
            line = lines.pop(0) # Column
            column_def, description = line.split(' -- ')
            column_def = column_def.removesuffix(',').strip()
            match = re.search(r'^([A-Za-z_?"]+) ([A-Za-z_0-9]+(?:\(.+?\))?)', column_def)
            assert match is not None
            col_name, col_type = match.groups()

            for from_, to_ in type_cast.items():
                if from_ in col_type:
                    col_type = col_type.replace(from_, to_)

            if '%s' in description:
                description = description.replace('%s', col_type.title())

            fprint_spec(f"- **{col_name.title()}** {description}\n")
            fprint_check(f"- **{col_name.title()}**: ")
            if "FK" in description:
                fprint_check("Foreign key from dimension table. ")
            if "BK" in description:
                fprint_check("Business key ")
            fprint_check(f"\n")

        fprint_spec("\n")

if __name__ == '__main__':
    main(sys.argv)