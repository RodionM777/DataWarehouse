import pandas as pd
import json
import random
import numpy as np
import re

def main():
    addresses = pd.read_csv('../input/addresses.csv')

    addresses["ADDRESS"] = addresses["NAZWA_ULICY"] + " " + addresses["NR"]
    addresses["POSTAL_CODE"] = addresses["KOD_POCZTOWY"]
    addresses["DISTRICT"] = addresses["DZIELNICA"]

    addresses = addresses[["DISTRICT", "ADDRESS", "POSTAL_CODE",]]

    addresses = addresses.sample(35).reset_index()
    addresses.index += 1

    addresses.to_csv("../input/locations.csv", index=True, index_label="ID")

if __name__ == '__main__':
    main()