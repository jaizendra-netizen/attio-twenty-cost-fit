# attio-twenty-cost-fit

An Elixir command-line tool for the comparison
[Attio vs Twenty](https://www.onegtmlab.dev/tool-directory/compare/attio-vs-twenty) in the OneGTMLab tool directory.
Give it the seats you need, the records you hold, whether you need custom objects or SSO, and how many records you want to load. It prints the cheapest Attio plan and the cheapest Twenty plan that cover the job, what each costs over the period, and how long a load takes at each API's published limits.
The page was verified on 25 Oct 2026 and read again on 28 Nov 2026; where it is silent the tool prints "not stated".

What the page says, and what the tool does with it:

- **Attio** is priced per user a month: Free (3 seats, 50,000 records, no custom objects), Plus $44 monthly or $35 annual (10 seats, 250,000 records, no custom objects), Pro $99 or $79 (unlimited seats, 1,000,000 records, custom objects). Enterprise is a custom quote. Hosted by Attio only.
- **Twenty** has unlimited seats and custom objects on every plan: self-hosted Free at $0 on your own infrastructure, Cloud Pro $12 monthly or $9 annual per user, Cloud Organization $25 or $19 (row-level permissions, SSO, custom domain). The page states no record cap for Twenty, so the tool does not invent one; the cost of running your own servers is not stated either.
- **API load:** Attio has no batch record endpoint, one record per call, with 25 writes a second. Twenty takes batches of up to 60 records per call; its call limit is 50 a minute on Pro and 100 on Organization in the pricing table, and 100 a minute in the API docs, so the tool prints all three times.

```bash
bin/attio-twenty-cost-fit --seats 6 --records 120000 --load 12000
bin/attio-twenty-cost-fit --seats 4 --custom-objects --cloud --monthly --months 3
bin/attio-twenty-cost-fit --seats 25 --records 400000 --sso
```

Prices change; re-read the page before you rely on a figure. Elixir 1.14 or later, no dependencies at run time.

## Install

Add `{:attio_twenty_cost_fit, "~> 1.0"}` to your deps, or clone the repository and run `bin/attio-twenty-cost-fit`.

## Test

```bash
mix test
```

The seat and record counts in `examples/` are made up for illustration. MIT licensed.
