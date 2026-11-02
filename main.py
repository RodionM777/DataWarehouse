import os
import generators

if __name__ == '__main__':
    os.chdir(os.path.dirname(os.path.realpath(__file__)) + '/generators/')
    generators.main()

