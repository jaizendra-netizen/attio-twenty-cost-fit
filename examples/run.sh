#!/bin/sh
# Example inputs are made up for illustration.
set -e
cd "$(dirname "$0")/.."
bin/attio-twenty-cost-fit --seats 6 --records 120000 --load 12000
bin/attio-twenty-cost-fit --seats 4 --custom-objects --cloud --monthly --months 3
bin/attio-twenty-cost-fit --seats 25 --records 400000 --sso
