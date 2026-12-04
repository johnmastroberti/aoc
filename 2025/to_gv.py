from sys import argv

outfile = open("out.gv", "w")

outfile.write("digraph mygraph {\n")

with open(argv[1]) as file:
    for line in file.readlines():
        first, rest = line.split(':')
        for x in rest.strip().split(' '):
            outfile.write(f"  {first} -> {x};\n")

outfile.write("}")
outfile.close()
