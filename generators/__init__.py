from . import ingredients
from . import locations
from . import machines
from . import snapshots

def main():
    ingredients.main()
    locations.main()
    machines.main()
    # import people
    snapshots.main()

if __name__ == '__main__':
    main()