import pandas as pd
import json
import random
import numpy as np
import re


def crop_laundry_machine_data(machine: dict, columns: list) -> dict:
    output = {}
    for column_path in columns:
        column_path, *alias = column_path.split(':', maxsplit=1)
        value = machine
        for column in column_path.split('.'):
            value = value[int(column)] if isinstance(value, list) else value.get(column, None)

        output[alias[0] if alias else column_path] = value
    return output

def __fix_base_attributes(base_attributes: list[dict]) -> dict:
    output = {}
    for attr in base_attributes:
        try:
            output[attr["attributes"][0]["name"]] = attr["attributes"][0]["value"][0]["name"]
        except (KeyError, TypeError) as e:
            from pprint import pprint
            pprint(attr)
            raise e
    return output


def flatten_laundry_machine_data(machine: dict, actions: dict) -> dict:
    output = machine
    for column, action in actions.items():
        output.update(action(output[column]))
        del output[column]
    return output


def replace_laundry_machine_data(machine: dict, actions: dict) -> dict:
    for column, action in actions.items():
        machine[column] = action(machine, column, machine[column])

    return machine

def main():
    with (open("../input/washing.json", encoding="utf-8") as washing,
          open("../input/drying.json", encoding="utf-8") as drying,
          open("../input/machines.json", "w", encoding="utf-8") as laundry, ):
        washing_machines = json.load(washing)["results"]
        drying_machines = json.load(drying)["results"]

        columns = [
            "name",
            "brand",
            "productName",
            "energyLabel.energyClass.value:energyClass",
            "symkar:serialNumber",
            "baseAttributes"
        ]

        washing_machines = [crop_laundry_machine_data(machine, columns) for machine in washing_machines if machine["brand"] != "Candy"]
        drying_machines = [crop_laundry_machine_data(machine, columns) for machine in drying_machines if machine["brand"] != "Candy"]

        actions = {
            "baseAttributes": __fix_base_attributes
        }

        washing_machines = [flatten_laundry_machine_data(machine, actions) for machine in washing_machines]
        drying_machines = [flatten_laundry_machine_data(machine, actions) for machine in drying_machines]

        actions = {
            "serialNumber": lambda _, __, value: value.replace("GS..", "").replace("GP..", "").replace("-", ""),
            "name":
                lambda machine, _, value: re.sub(string = value
                    .replace(machine["productName"].title() + ' ', '')
                    .replace('Funkcje AI', '')
                    .replace('Zdalne sterowanie', '')
                    .replace('Zdalne starowanie', '')
                    .replace('obr/min', 'RPM')
                    .replace('/min', 'RPM')
                    .replace('Seria', 'Series')
                    .replace('/', '')
                    .replace('-', '')
                ,
                    pattern=machine['serialNumber'],
                    repl='',
                    flags = re.IGNORECASE
                ),
            "productName": lambda _, __, value: {"suszarka": "Dryer", "pralka": "Washing Machine"}[value],
        }

        washing_machines = [replace_laundry_machine_data(machine, actions) for machine in washing_machines]
        drying_machines = [replace_laundry_machine_data(machine, actions) for machine in drying_machines]

        columns = [
            "name",
            "brand",
            "productName",
            "energyClass",
            "serialNumber",
            "Wymiary (GxSxW):dimensions",
            "Zu\u017cycie pr\u0105du (100 cykli):powerUsage",
            "Pojemno\u015b\u0107:capacity",
        ]

        washing_machines = [crop_laundry_machine_data(machine, columns) for machine in washing_machines]
        drying_machines = [crop_laundry_machine_data(machine, columns) for machine in drying_machines]

        actions = {
            "powerUsage": lambda _, __, value: value.replace("zł", "PLN"),
            "capacity": lambda _, __, value: value.replace(" ", "").replace(",", "."),
            "name": lambda machine, __, value:
                re.sub(
                    string=re.sub(
                        " [,0-9]+? ?cm ?",
                        "",
                        re.sub(
                            " [,0-9]+? ?RPM",
                            "",
                            value
                        ),
                    ),
                    repl = "",
                    pattern=machine["capacity"]
                ),
        }

        washing_machines = [replace_laundry_machine_data(machine, actions) for machine in washing_machines]
        drying_machines = [replace_laundry_machine_data(machine, actions) for machine in drying_machines]

        machines = washing_machines + drying_machines

        for machine in machines:
            for column, value in machine.items():
                machine[column] = value.strip() if value else None

        machines = json.loads(re.sub(r'\s+', ' ', json.dumps(machines)))

        json.dump(machines, laundry, indent=4)


        with open('../output/unique-machines.csv', 'w', encoding="utf-8") as f:
            f.write(
                '{},{},{},{},{}\n'.format(
                    "serialNumber",
                    "brand",
                    "name",
                    "productType",
                    "capacity",
                )
            )

            random.shuffle(machines)
            chosen_machines = machines[:20]
            for machine in chosen_machines:
                f.write(
                    '{},{},{},{},{}\n'.format(
                        machine["serialNumber"],
                        machine["brand"],
                        machine["name"] + (" " + machine["serialNumber"] if machine["brand"] == machine["name"] else ""),
                        machine["productName"],
                        machine["capacity"].replace("kg", ""),
                    )
                )

    # ----- CREATE MACHINE TABLE SQL
    # addresses = pd.read_csv("../input/locations.csv")
    # machines = pd.read_csv("../output/unique-machines.csv")
    #
    # df = pd.DataFrame(
    #     columns=["machine_serial", "type", "location_id"]
    # )
    #
    # for address in addresses.iloc:
    #     chosen_machines = machines.sample(random.randint(3, 6))
    #
    #     for machine in chosen_machines.iloc:
    #         for _ in range(random.randint(2, 5)):
    #             df.loc[-1] = ([
    #                 machine["serialNumber"],
    #                 machine["productType"],
    #                 address["ID"]
    #             ])
    #             df.index += 1
    #
    # index = df.index.to_list()
    # np.random.shuffle(index)
    # df.index = index
    # df = df.sort_index()
    #
    # df.to_csv("../output/all-machines.csv", index=True, index_label="machine_id")

if __name__ == '__main__':
    main()