import sys
import re
from functools import partial

def main(args=None):
    _, filename, *_ = args

    with open(filename, "r", encoding="utf-8") as f:
        lines = [line.strip() for line in f]

    output = open(filename + ".md", "w", encoding="utf-8")
    fprint = partial(print, file=output, end="")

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
        assert match is not None
        table_name ,= match.groups()

        fprint(f"### {table_name.capitalize()} {table_type.title()}\n")
        fprint(f"*{table_desc}*\n")

        if lines[0].startswith("("):
            _, lines.pop(0)

        while lines and not lines[0].startswith("primary key"):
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

            fprint(f"- **{col_name.title()}** {description}\n")

        fprint("\n")

if __name__ == '__main__':
    main(sys.argv)