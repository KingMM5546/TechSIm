"""Usage from repository root: python -B production/table/build.py PATH_TO_SCANS [name ...]"""
from tablelib import *
import instruments
import handtools
import casework
import workbench
import drawers
import consumables


def main():
    jobs={"lamp":instruments.lamp, "iron":instruments.iron, "meter":instruments.meter,
          "loupe":instruments.loupe, "solder":instruments.solder, "tools":handtools.tools,
          "mat":workbench.mat, "casework":casework.cabinet, "drawer":drawers.drawers,
          "supplies":consumables.desk}
    if not (SCANS/'Wood066').exists():
        raise SystemExit("Expected AmbientCG scans unpacked under "+str(SCANS))
    for k in sys.argv[2:] or jobs:
        if k not in jobs:
            raise SystemExit(f"Unknown group {k}, use {', '.join(jobs)}")
        jobs[k]()


if __name__=='__main__':
    main()

