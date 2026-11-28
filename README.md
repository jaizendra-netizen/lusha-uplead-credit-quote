# lusha-uplead-credit-quote

A Lua command-line tool for the comparison
[Lusha vs UpLead](https://www.onegtmlab.dev/tool-directory/compare/lusha-vs-uplead) in the OneGTMLab tool directory.
Give it a number of contacts and how many of them you also want a phone for. It prints what each vendor charges in credits, which plans cover the job and what they cost, whether the plan has API access, and how many API calls and how much time it takes at each vendor's published limits.
The page was verified on 25 Oct 2026 and read again on 28 Nov 2026; where it is silent the tool prints "not stated".

What the page says, and what the tool does with it:

- **Credits:** Lusha charges 1 credit per verified email and 5 per phone number, and an API search costs 1 credit per 1 to 25 results. UpLead charges 1 credit per contact, which unlocks the email and the mobile direct dial together, and skips contacts whose email fails verification. A miss is not charged on Lusha according to its billing FAQ, although one Lusha intro page differs; the `--found` option applies that.
- **Plans:** Lusha Free gives 40 credits a month; Starter is $49.90 monthly or $37.45 annual ($449.10 a year, 400 credits a month or 4,800 a year); Pro $69.90 or $52.45 ($629.10 a year, 600 or 7,200); Premium $399.90 or $299.95 ($3,599.10 a year) at the slider's default of 3,400 credits a month. Scale is a custom quote. Lusha does not publish a price for extra credits, so a plan that is too small is reported as short, never multiplied. UpLead Essentials is $99 monthly or $74 annual (170 credits a month, 2,040 a year, extra credits $0.60 each); Plus is $199 or $149 (400 a month, 4,800 a year, extra $0.50). Professional is a custom quote.
- **API:** Lusha takes up to 100 contacts a call at 25 requests a second. UpLead has no bulk endpoint and allows 500 requests a minute. The Essentials plan card lists no API; the page's comparison table ticks the Enrichment API on Plus and the full API on Professional, so `--api` flags the plans accordingly.

```bash
lua bin/lusha-uplead-credit-quote --contacts 3000 --phones 400 --found 0.85
lua bin/lusha-uplead-credit-quote --contacts 900 --billing monthly --months 3 --api
lua bin/lusha-uplead-credit-quote --contacts 1200 --searched 600
```

Prices change; re-read the page before you rely on a figure. Lua 5.1 or later, no dependencies.

## Install

```bash
luarocks install lusha-uplead-credit-quote
```

## Test

```bash
lua tests/run.lua
```

The contact counts and rates in `examples/` are made up for illustration. MIT licensed.
