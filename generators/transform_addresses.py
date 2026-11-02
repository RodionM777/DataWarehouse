import json
import csv
from pprint import pprint
import pandas as pd


with open("../input/addresses.json") as f:
    addresses = json.load(f)

    addresses = list(addr["attributes"] for addr in addresses)


df = pd.DataFrame.from_records(addresses, index="ID")

df = df.dropna(how="all", axis=1).sort_values(by=["ID"], ascending=True)

print(df.head())
print(df.describe())
print(df.dtypes)

df.to_csv("../input/addresses.csv", index=False)