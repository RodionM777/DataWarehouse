import json
import re

from .machines import *

def main():
    with (open("../input/ingredient.json", encoding="utf-8") as ingredient, ):
        ingredients = json.load(ingredient)["results"]

    columns = [
        "name",
        "brand",
    ]

    ingredients = [crop_laundry_machine_data(ingredient, columns) for ingredient in ingredients]

    def fix_name(ingredient: dict, _: str, value: str):
        return value[
                value.find(ingredient["brand"]):
                list(
                    re.finditer(
                        r"[0-9]",
                        value[value.find(ingredient["brand"]):])
                )[0].start(0) + value.find(ingredient["brand"])].strip()

    actions = {
        "name": fix_name
    }

    ingredients = [replace_laundry_machine_data(ingredient, actions) for ingredient in ingredients]

    ingredients = pd.DataFrame(ingredients)

    ingredients["intensity"] = random.choices(["Low", "Medium", "High"], weights=[.6, .3, .1], k=len(ingredients))

    ingredients.index += 1

    ingredients = ingredients.drop(columns=["brand"])

    ingredients.to_csv("../input/ingredients.csv", index=True, index_label="ingredient_id")

if __name__ == '__main__':
    main()