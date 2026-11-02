import pandas as pd
import re
import numpy as np
import random


with (open('../input/fullnames.csv', encoding='UTF-8', mode='r') as names,
      open('../output/1000-fullnames.csv', encoding='UTF-8', mode='w') as names1000):

    names = names.readlines()

    random.shuffle(names)

    names1000.writelines(["name,surname\n"] + names[:1000])
