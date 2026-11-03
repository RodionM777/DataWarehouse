import re
import sys
import io
import json
from dataclasses import dataclass
from functools import partial

type_aliases = {
    "bigserial" : "numerical",
    "bigint" : "numerical",
    "int": "numerical",
}

domain_type_mapping = {
    "varchar": "string characters",
    "text": "long string",
    "time": "time interval",
    "interval": "time offset"
}

@dataclass
class Column:
    name: str
    type: str
    ref: 'Table | None' = None
    constraint_name: str = ''
    on_update: str = ''
    on_delete: str = ''
    comment: str | None = None
    domain: str | None = None
    auto_increment: bool = False
    nullable: bool = True
    primary: bool = False
    unique: bool = False
    self: 'Table | None' = None
    sole_primary: bool = False

    def __post_init__(self):
        if 'serial' in self.type:
            self.auto_increment = True
        if self.type in type_aliases:
            self.type = type_aliases[self.type]

    def __repr__(self):
        name = self.name if not self.primary else f'[{self.name}]{{.underline}}'
        reference = f" REF {self.ref.name.title()}" if self.ref is not None else ""
        return f"{name}{reference}"

@dataclass
class Table:
    name: str
    columns: list[Column]
    is_pointed_to: bool = False
    description: str = ''
    estimated_size: str = ''
    is_edge: bool = True

    def __repr__(self):
        return f"{self.name.title()}(" + ", ".join(repr(col) for col in self.columns) + ")"

    def __post_init__(self):
        sole_primary = sum(map(lambda x: x.primary, self.columns))
        for column in self.columns:
            column.self = self
            if column.primary and sole_primary:
                column.sole_primary = True


def main() -> int:
    with open(sys.argv[1]) as f:
        lines: list[str] = f.read().splitlines()

    lines = [line.strip() for line in lines]
    tables: dict[str, Table] = dict()
    enums: dict[str, tuple[str]] = dict()

    while True:
        while lines and not lines[0].startswith("create table"):
            if (line := lines.pop(0)).startswith("create type"):
                enum = re.search(r'^create type ([a-zA-Z_]+) as enum (\([a-zA-Z ,\'-]+\))', line)
                enum_name, elements = enum.groups()
                enums[enum_name] = eval(elements)
        try:
            table_name, = re.search(r'^create table ([a-zA-Z_]+)', lines.pop(0)).groups()
        except IndexError:
            break
        
        columns: list[tuple[str, str, bool]] = []
        while not lines[0].startswith("primary key"):
            line = lines.pop(0)
            column = re.search(r'^([a-z_]+)\s+([a-z_]+)', line)
            if column is not None:
                columns.append(column.groups() + (not line.removesuffix(",").endswith("not null"),))

        primary_keys = re.search(
            r'^primary key \(([A-Za-z_ ,]+)\)', lines.pop(0)).groups()[0].split(', ')

        # TODO: foreign key between primary keys also should be taken into account
        # with distinction to composite primary keys (they do not count,
        # unless the foreign key relation utilizes all of them)
        unique_fields: list[str] = []
        while not lines[0].startswith("constraint") and not lines[0].startswith(");"):
            if (unique := re.search(r'^unique \(([a-z_,]+)\)', lines.pop(0))) is not None:
                unique, = unique.groups()
                unique_fields.extend(unique.split(", "))

        foreign_keys: list[tuple[str, str]] = []
        while not lines[0].startswith(");"):
            if (line := lines.pop(0)).startswith("constraint"):
                constraint_name, = re.search(r'^constraint ([a-z_]+)', line).groups()
                if (line := lines.pop(0)).startswith("foreign key"):
                    foreign_key = re.search(
                        r"^foreign key \(([a-z_]+)\) references ([a-zA-Z_]+)(?:\([a-zA-Z_]+\))? "
                        r"on update ([a-z_ ]+) on delete ([a-z_ ]+)", line)
                    foreign_keys.append((constraint_name, *foreign_key.groups()))

        table_columns = { name : Column(name, type_, nullable=nullable) for name, type_, nullable in columns }
        constraint_to_column : dict[str, Column] = dict()
        for constraint_name, key_name, table, on_update, on_delete in foreign_keys:
            table_columns[key_name].ref = tables[table]
            tables[table].is_edge = False
            table_columns[key_name].constraint_name = constraint_name
            table_columns[key_name].on_update = \
                'modify the referencing record'if on_update == 'cascade' else f'{on_update} the update'
            table_columns[key_name].on_delete = \
                'remove the referencing record' if on_delete == 'cascade' else f'{on_delete} the deletion'
            constraint_to_column[constraint_name] = table_columns[key_name]

        for key_name in primary_keys:
            table_columns[key_name].primary = True

        for key_name in unique_fields:
            table_columns[key_name].unique = True

        table_comments: dict[str, str] = dict()
        for _ in range(len(foreign_keys) + len(table_columns) + 1):
            while lines and not (line := lines.pop(0)).startswith("comment on"):
                pass

            if line.startswith("comment on column"):
                column_name, domain = re.search(
                    r"^comment on column [A-Za-z_]+\.([A-Za-z_]+) is '(.+)';$", line
                ).groups()
                table_columns[column_name].domain = domain
            elif line.startswith("comment on constraint"):
                constraint_name, comment = re.search(
                    r"^comment on constraint ([A-Za-z_]+) on [A-Za-z_]+ is '(.+)';$", line
                ).groups()
                constraint_to_column[constraint_name].comment = comment
            elif line.startswith("comment on table"):
                comment, = re.search(
                    r"^comment on table .+ is '(.*)';$", line
                ).groups()
                table_comments[table_name] = comment

        tables[table_name] = Table(table_name, list(table_columns.values()))

        for table_name, description in table_comments.items():
            tables[table_name].description = description

    with open(f'{sys.argv[1]}.rds', "w") as f:
        print(*tables.values(), sep='\n', file=f)

    with open(f'{sys.argv[1]}.dot', "w") as f:
        fprint = partial(print, file=f)
        fprint('digraph Laundry {')
        fprint('rankdir = "LR";')
        fprint('compound=true;')
        fprint('node [fontname="Helvetica,Arial,sans-serif"]')
        fprint('edge [fontname="Helvetica,Arial,sans-serif"]')
        fprint('graph [ranksep=0.7,nodesep=0.9]')
        for table in tables.values():
            fprint(f'"{table.name}" [')
            fprint(f'\tlabel = <<table border="0" cellspacing="1" cellpadding="3">')
            fprint(f'\t\t<tr><td port="fn" border="1" bgcolor="lightgray">'
                   f'<b>{table.name}</b>'
                   f'</td></tr>')
            for i, column in enumerate(table.columns):
                fprint(f'\t\t<tr><td port="f{i}" border="1">'
                       f'&nbsp;{('<u><i>' + column.name + '&nbsp;&nbsp;(PK)</i></u>') if column.primary else column.name}'
                       f'{'<i>&nbsp;&nbsp;(FK)</i>' if column.ref else ''}'
                       f' : {column.type} {'enum' if column.type in enums else ''}&nbsp;'
                       f'</td></tr>')
            fprint('\t</table>>')
            fprint(f'\tshape = "none"')
            fprint('];')
            for i, column in enumerate(table.columns):
                if not column.ref:
                    continue

                if column.unique:
                    taillabel = "0..1" #if column.self.is_edge else "1"
                else:
                    taillabel = "0..N" # if column.nullable or (column.self.is_edge and
                        #(not column.sole_primary) and column.primary) else "1..N"

                fprint(f'"{table.name}":f{i} -> '
                       f'"{column.ref.name}":f0 '
                       f'[label="{(column.comment or ";").split(';', maxsplit=1)[0]}", '
                       # f'{"dir=\"none\"," if column.unique else ""} '
                       f'headlabel={"\"1\"" if not column.ref.is_pointed_to else "\"\""},'
                       f'labeldistance=2;'
                       f'taillabel=\"{taillabel}\",'
                       f']')
                column.ref.is_pointed_to = True
        fprint("}")

    with (open(f'{sys.argv[1]}.md', "w") as f,
          open(f'{sys.argv[1]}.template.md', "r") as template,
          open(f'{sys.argv[1]}.rds', "r") as rds,
    ):
        description: io.StringIO = io.StringIO()

        for table in tables.values():
            description.write(f"\n**{table.name.title()}**: {table.description}\n\n")
            for column in table.columns:
                col_description, domain = (column.domain or "xDomain:y").split("Domain:")
                if column.name == 'connection_id':
                    print(column.type)
                optionality = "(Optional)" if (column.nullable and not column.primary) and not column.auto_increment else "(Required)"
                enum = enums.get(column.type, "")
                ref_type = f"(Set of ids from {column.ref.name.title()})" if column.ref else ""
                type_ = domain_type_mapping.get(column.type, column.type).title() if column.type not in enums else "Enum of"
                description.write(f"- **{column.name}**:\n"
                                  f"\t- {col_description} {optionality}.\n"
                                  f"\t- *Domain*: {type_}{domain} {enum}{ref_type}.\n")
                if column.ref is not None:
                    left, right = (column.comment or '; {} {} {}').split(';', maxsplit=1)
                    description.write(f"\t- *Relation Definition*: {table.name.title()} {left} {column.ref.name.title()}"
                                      f"\\newline\t- {right.format(table.name.title(), column.ref.name.title(), left)}\n")
                    # description.write(f"\\newline\t- On foreign key update, the table should {column.on_update}.\n")
                    # description.write(f"\\newline\t- On foreign key delete, the table should {column.on_delete}.\n")

        f.write(
            template.read().format(
                f"{sys.argv[1]}.svg",
                description.getvalue(),
                ''.join([f"- {line}" for line in rds.read().splitlines(keepends=True)])
            )
        )
    return 0


if __name__ == '__main__':
    exit(main())