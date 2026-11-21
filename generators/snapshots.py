import csv
import io
import random
import typing
from datetime import datetime, timedelta
from faker import Faker
import pandas as pd
import numpy as np
import datetime as dt
from openpyxl import Workbook
from typing import Any
import shutil

def make_ingredients(filename) -> tuple[int, Any]:
    with open(filename, encoding='utf-8') as f:
        csv_reader = csv.DictReader(f)
        ingredients = list(csv_reader)
    # NUM_INGREDIENTS = len(ingredients)
    return len(ingredients), ingredients

def make_fullnames(filename, count) -> tuple[int, Any]:
    with open(filename, encoding='utf-8') as f:
        csv_reader = csv.reader(f)
        names = list(csv_reader)
        random.shuffle(names)
        names = names[:count]
        persons = [
            {'person_id': i, 'name': name, 'surname': surname}
            for i, (name, surname) in enumerate(names, start=1)
        ]
    return count, persons

def make_locations(filename) -> tuple[int, Any]:
    with open(filename, encoding='utf-8') as f:
        csv_reader = csv.DictReader(f)

        excel_sheet1 = [
            {
                'location_id': loc['ID'],
                'district_name': loc['DISTRICT'],
                'street_and_building': loc['ADDRESS'],
                'postal_code': loc['POSTAL_CODE']
            } for loc in csv_reader]

    return len(excel_sheet1), excel_sheet1

def make_machines(filename) -> tuple[int, Any]:
    with open(filename, encoding='utf-8') as f:
        csv_reader = csv.DictReader(f)

        excel_sheet2 = [
            {
                'machine_serial': m['serialNumber'],
                'manufacturer_brand': m['brand'],
                'precise_appliance_model': m['name'],
                'appliance_model': m['productType'],
                'max_load_capacity_kg': m['capacity'],
            } for m in csv_reader
        ]

    return len(excel_sheet2), excel_sheet2

def make_ceo_excel(filename, *sheets: tuple[str, Any]) -> None:
    workbook = Workbook()
    workbook.remove(workbook.active)

    for sheet_name, sheet_data in sheets:
        sheet = workbook.create_sheet(sheet_name)

        sheet.append(tuple(sheet_data[0].keys()))
        for row in sheet_data:
            sheet.append(tuple(row.values()))
    workbook.save(filename)

def make_machine_locations(
        addresses: pd.DataFrame,
        machines: pd.DataFrame,
        *,
        machine_types_per_location: tuple[int, int] = (3, 6),
        machine_type_count: tuple[int, int] = (3, 8)
) -> tuple[int, Any]:
    df = pd.DataFrame(
        columns=["machine_serial", "location_id"]
    )

    for address in addresses.iloc:
        chosen_machines = machines.sample(random.randint(*machine_types_per_location))

        for machine in chosen_machines.iloc:
            for _ in range(random.randint(*machine_type_count)):
                df.loc[-1] = ([
                    machine["machine_serial"],
                    address["location_id"]
                ])
                df.index += 1

    index = df.index.to_list()
    np.random.shuffle(index)
    df.index = index
    df.index += 1
    df = df.sort_index()

    machines = df.reset_index(names="machine_id").to_dict(orient="records")
    return len(machines), machines

def reset_index[T: list[Any]](table: T, index_label, start=0) -> T:
    for i, row in enumerate(table, start=start):
        row[index_label] = i
    return table

def find_overlapping_dates(iterable, key=None):
    it = iter(sorted(iterable, key=key))
    to_remove = []
    prev = next(it)
    while (curr := next(it, None)) is not None:
        left_start = dt.datetime.strptime(prev['start_datetime'], '%Y-%m-%d %H:%M:%S')
        right_start = dt.datetime.strptime(curr['start_datetime'], '%Y-%m-%d %H:%M:%S')

        left_dur = dt.datetime.strptime(prev['duration'], "%H:%M:%S")
        right_dur = dt.datetime.strptime(curr['duration'], "%H:%M:%S")

        left_end = left_start + dt.timedelta(hours=left_dur.hour, minutes=left_dur.minute, seconds=left_dur.second)
        right_end = right_start + dt.timedelta(hours=right_dur.hour, minutes=right_dur.minute, seconds=right_dur.second)

        if left_start < right_end and left_end > right_start:
            to_remove.append(curr)

        prev = curr
    return to_remove

def make_usages(
    fake: Faker,
    /,
    _range: range,
    start_date: datetime,
    _timedelta: tuple[int, int],
    machines: list[dict[str, Any]],
    serial_to_spec: dict[str, dict],
    *,
    num_persons: int,
    num_ingredients: int,
) -> tuple[int, Any, Any]:
    t1_usages, t1_satisfactions = [], []

    for i in _range:
        usage_date = start_date + timedelta(minutes=random.randint(*_timedelta))
        machine = random.choice(machines)
        spec = serial_to_spec[machine['machine_serial']]

        usage = {
            'usage_id': i,
            'machine_id': machine['machine_id'],
            'person_id': random.randint(1, num_persons),
            'start_datetime': usage_date.strftime('%Y-%m-%d %H:%M:%S'),
            'duration': f"{dt.timedelta(minutes=random.randint(30, 120))}",
            'ingredient_id': random.choice([random.randint(0, num_ingredients) or ''])
                if spec['precise_appliance_model'] != 'Dryer' else '',
            'load': round(random.uniform(0.5, float(spec['max_load_capacity_kg'])), 2) # Load in kg
        }
        t1_usages.append(usage)

        t1_satisfactions.append({
            'usage_id': i,
            'level': random.randint(1, 5),
            'description': fake.sentence() if random.random() > 0.4 else ''
        })
    assert (len(t1_usages) == len(t1_satisfactions))
    return len(t1_usages), t1_usages, t1_satisfactions

def remove_overlapping(usages, satisfactions, start=0) -> tuple[int, Any, Any]:
    usages = reset_index(usages, 'usage_id', start=start)
    satisfactions = reset_index(satisfactions, 'usage_id', start=start)
    to_remove, offset = find_overlapping_dates(usages, key=lambda x: (x["machine_id"], x["start_datetime"])), 1

    for i, removed in enumerate(to_remove, start=start):
        index = int(removed["usage_id"]) - i
        del usages[index]
        del satisfactions[index]

    print(f"Removed {len(to_remove)} overlapping dates per machine.")

    usages = reset_index(usages, 'usage_id', start=start)
    satisfactions = reset_index(satisfactions, 'usage_id', start=start)
    to_remove, offset = find_overlapping_dates(usages, key=lambda x: (x["person_id"], x["start_datetime"])), 1
    for i, removed in enumerate(to_remove, start=start):
        index = int(removed["usage_id"]) - i
        del usages[index]
        del satisfactions[index]

    print(f"Removed {len(to_remove)} overlapping dates per person.")
    return len(usages), usages, satisfactions


# Helper function to write CSV files
def write_csv(filename, data, fieldnames, *, mode='w', header=True):
    with open(filename, mode=mode, newline='', encoding='utf-8') as f:
        writer = csv.DictWriter(f, fieldnames=fieldnames)
        if header:
            writer.writeheader()
        for row in data:
            writer.writerow(row)

def main():
    fake = Faker()

    NUM_PERSONS = 6000
    USAGE_ROWS_T1 = 600000  # T1 Fact rows
    USAGE_ROWS_T2 = 400000  # T2 New Fact rows (Total 1M)

    print("Initializing Data Generator for Clean BoI...")

    NUM_INGREDIENTS, ingredients = make_ingredients('../input/ingredients.csv')
    NUM_PERSONS, persons = make_fullnames('../input/fullnames.csv', NUM_PERSONS)

    NUM_LOCATIONS, excel_sheet1 = make_locations("../input/locations.csv")
    locations = [{'location_id': i['location_id']} for i in excel_sheet1]

    _, excel_sheet2 = make_machines('../output/unique-machines.csv')
    serial_to_spec = dict([(m['machine_serial'], m) for m in excel_sheet2])

    make_ceo_excel('../output/ceo_excel.xlsx', ("Locations", excel_sheet1), ("Machines", excel_sheet2))

    _, machines = make_machine_locations(pd.DataFrame(excel_sheet1), pd.DataFrame(excel_sheet2))

    # Write T1 Dimensions & Excel files
    write_csv('../output/locations.csv', locations, ['location_id'])
    # write_csv('../output/ingredient.csv', ingredients, ['ingredient_id', 'name', 'intensity'])
    write_csv('../output/T1_person.csv', persons, ['person_id', 'name', 'surname'])
    write_csv('../output/T1_machine.csv', machines, ['machine_id', 'machine_serial', 'location_id'])
    write_csv('../output/ceo_excel_sheet1.csv', excel_sheet1, ['location_id', 'district_name', 'street_and_building', 'postal_code'])
    write_csv('../output/ceo_excel_sheet2.csv', excel_sheet2, ['machine_serial', 'manufacturer_brand', 'precise_appliance_model', 'appliance_model', 'max_load_capacity_kg'])

    # --- 2. GENERATE T1 FACTS ---
    print(f"Generating T1 Facts (~{USAGE_ROWS_T1} rows)...")

    t1_count, t1_usages, t1_satisfactions = make_usages(
        fake,
        range(1, USAGE_ROWS_T1 + 1),
        datetime(2024, 1, 1),
        (1, 500000),
        machines,
        serial_to_spec,
        num_persons=NUM_PERSONS,
        num_ingredients=NUM_INGREDIENTS,
    )

    t1_count, t1_usages, t1_satisfactions = remove_overlapping(t1_usages, t1_satisfactions, 1)

    t1_usages = reset_index(t1_usages, 'usage_id', start=1)
    t1_satisfactions = reset_index(t1_satisfactions, 'usage_id', start=1)

    write_csv('../output/T1_usage.csv', t1_usages, ['usage_id', 'machine_id', 'person_id', 'start_datetime', 'duration', 'ingredient_id', 'load'])
    write_csv('../output/T1_satisfaction.csv', t1_satisfactions, ['usage_id', 'level', 'description'])

    print(f"Generated T1 Facts ({t1_count} rows)...")

    # --- 3. GENERATE T2 (Dimension Changes & New Facts) ---
    print("Applying dimension changes for T2 snapshot...")
    # Change 1: 50 people change their surnames (Dimension change requirement)
    for i in range(1500, 1550):
        persons[i]['surname'] = fake.last_name()

    # Change 2: 3000 new people start using the network
    with open('../input/fullnames.csv', encoding='utf-8') as f:
        csv_reader = csv.reader(f)
        names = list(csv_reader)
        random.shuffle(names)
        names = names[:2000]
        persons += [
            {'person_id': i, 'name': name, 'surname': surname}
            for i, (name, surname) in enumerate(names, start=1 + NUM_PERSONS)
        ]

    NUM_PERSONS = len(persons)

    # Change 3: 10% machines are relocated to new locations
    for i in range(int(.1 * len(machines))):
        machine = random.choice(machines)
        machine['location_id'] = random.randint(1, NUM_LOCATIONS)

    write_csv('../output/T2_person.csv', persons, ['person_id', 'name', 'surname'])
    write_csv('../output/T2_machine.csv', machines, ['machine_id', 'machine_serial', 'location_id'])

    print(f"Generating T2 Expanded Facts (~{USAGE_ROWS_T2} rows)...")

    t2_count, t2_usages, t2_satisfactions = make_usages(
        fake,
        range(USAGE_ROWS_T1 + 1, USAGE_ROWS_T1 + USAGE_ROWS_T2 + 1),
        datetime(2025, 1, 1),
        (1, 300000),
        machines,
        serial_to_spec,
        num_persons=NUM_PERSONS,
        num_ingredients=NUM_INGREDIENTS,
    )

    t2_count, t2_usages, t2_satisfactions = remove_overlapping(t2_usages, t2_satisfactions, USAGE_ROWS_T1 + 11)

    t2_usages = reset_index(t2_usages, 'usage_id', start=t1_count + 1)
    t2_satisfactions = reset_index(t2_satisfactions, 'usage_id', start=t1_count + 1)

    t2_count += t1_count
    t2_usages = t1_usages + t2_usages
    t2_satisfactions = t1_satisfactions + t2_satisfactions

    write_csv('../output/T2_usage.csv', t2_usages, ['usage_id', 'machine_id', 'person_id', 'start_datetime', 'duration', 'ingredient_id', 'load'], mode='w')
    write_csv('../output/T2_satisfaction.csv', t2_satisfactions, ['usage_id', 'level', 'description'], mode='w')

    print(f"Generated T2 Expanded Facts ({t2_count} rows)...")

    print("Data generation complete successfully!")

    print("Copying Input Files...")
    shutil.copy("../input/ingredients.csv", "../output/ingredients.csv")
    shutil.copy("../input/DATE.csv", "../output/DATE.csv")
    shutil.copy("../input/TIME.csv", "../output/TIME.csv")

if __name__ == '__main__':
    main()