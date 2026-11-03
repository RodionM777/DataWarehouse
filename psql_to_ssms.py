import sys
import re
from functools import partial
from operator import getitem


def main() -> int:
    with open(sys.argv[1], "r") as f:
        lines = f.read().splitlines()
        lines = [line.strip() for line in lines]

    output = open(f'{sys.argv[1]}.ssms.sql', "w")
    insert_template = open(f'{sys.argv[1]}.insert.template', "w")
    fprint = partial(print, file=output, end="")
    insert_template_print = partial(print, file=insert_template, end="")
    enums: dict[str, tuple[str]] = dict()

    global_type_cast: dict[str, str] = {
        'bigserial': 'bigint identity(1, 1)',
        'serial': 'bigint identity(1, 1)',
        'text': 'varchar(max)',
        'interval': 'time',
        'boolean': 'tinyint',
        'timestamp': 'datetime2',
        'datetime': 'datetime2',
    }

    while True:
        while lines and not lines[0].startswith("create table"):
            if (line := lines.pop(0)).startswith("create type"):
                enum = re.search(r'^create type ([a-zA-Z_]+) as enum (\([a-zA-Z ,\'-]+\))', line)
                enum_name, elements = enum.groups()
                enums[enum_name] = eval(elements)

        try:
            table_name, = re.search(r'^create table ([a-zA-Z_]+)', line := lines.pop(0)).groups()
            fprint(f"create table \"{table_name}\"", end="\n")
        except IndexError:
            break

        columns: list[tuple[str, str, bool, bool]] = []
        column_regex = re.compile(r'^([a-zA-Z_]+)\s+([a-zA-Z_]+)')
        default_cast_regex = re.compile(r'(::[a-zA-Z_ ()0-9\'-]+?) ?(?:not null)?,')
        enum_type: tuple[str, str] | None = None

        while lines and not (line := lines.pop(0)).startswith("primary key"):
            column = re.search(column_regex, line)
            if column is None:
                fprint(line)
                continue
            name, type_ = column.groups()
            new_type: str | None = None

            if 'boolean' in type_:
                line = (line.replace("true", "1   ")
                        .replace("false", "0    "))

            if type_ in enums:
                enum_type = (name, type_)
                new_type = f'{'varchar(255)':<{len(type_)}}'
                left, right = line.rsplit(type_, maxsplit=1)
                line = left + new_type + right
            elif type_ in global_type_cast:
                new_type = global_type_cast[type_]
                print("-" * 80)
                print(repr(line))
                column_name, remainder = re.split(r'\s+', line, maxsplit=1)
                sep = line.replace(remainder, "").replace(column_name, "")
                if not sep.isspace():
                    print(sep.__repr__(), repr(column_name), repr(remainder), sep=" | ")
                line = column_name + sep + remainder.replace(type_, f'{new_type:>{len(type_)}}')
                print(repr(line))

            type_name_diff = 0 if new_type is None else len(type_) - len(new_type)
            if (res := re.search(default_cast_regex, line)) is not None:
                type_cast, = res.groups()
                line = line.replace(type_cast, ' ' * (len(type_cast) + type_name_diff))

            fprint(f"\n    {line}")
            columns.append(column.groups() + ('default' in line or 'identity' in line,))
        fprint(f"\n    {line}")
        insert_template_print(f"insert into {table_name}")
        insert_template_print(f"({', '.join(
            [name for name, _, default in columns if not default]
        )})\n")
        check_cast_regex = re.compile(r'(::[a-zA-Z_]+)')
        while lines and not (line := lines.pop(0)).startswith(");"):
            if (res := re.search(check_cast_regex, line)) is not None:
                type_cast, = res.groups()
                line = line.replace(type_cast, '')
            line = line.replace(" restrict", " no action")
            line = line.replace("similar to", "like")

            if (match := re.search(r'(foreign key \([a-zA-Z_]+\) references )([a-zA-Z_]+)', line)) is not None:
                prefix, ref_name = match.groups()
                repl_str = f'{prefix}"{ref_name}"'
                line = line.replace(prefix + ref_name, repl_str)

            indent = "    "
            if line.startswith("foreign") \
            or line.startswith("check"):
                indent *= 2
            fprint(f"\n{indent}{line}")

        if enum_type is not None:
            col_name, enum_name = enum_type
            fprint(f',\n    constraint {table_name}_enum_check_{col_name}')
            fprint(f'\n        check( {col_name} in {repr(enums[enum_name])} )')
        fprint("\n);", end="\n\n")
    return 0


if __name__ == '__main__':
    exit(main())