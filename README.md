# Bullion Lab

Reproduce a monthly allocation review for fictional gold and silver lots. Then inspect a dated research observation and try using it as a quote. The engine must reject it.

The dashboard runs on loopback with one in-memory SQLite database. All browser quotes use **15 November 2026 at 17:00 UTC**, frozen for the exercise. Nothing trades, polls a provider, sends a notification or retains server data across restarts. Only enter invented examples. Exports omit free-text notes but retain fictional lot names, costs and dates. An exported file survives shutdown.

## Compare the clients

Run the [Bullion Ledger example for Mac and iPhone](apple/README.md) or start the web dashboard below. They use independent storage. Neither transfers holdings to the other. The [comparison](integration/README.md) uses one dated fictional input across Swift, TypeScript and Python.

## Try it

Use Node 24.9 or later, npm and Python 3.10 or later. From this folder, install the locked packages once with registry access. The demo itself uses local inputs.

    npm ci --ignore-scripts --no-audit --no-fund
    node build.mjs demo.ts

Open http://127.0.0.1:4173 on a trusted machine. Two half-ounce fictional pieces at CAD 3,000 per fine troy ounce total CAD 3,000. With a 10% target, exchanging CAD 300 at spot holds the total constant. A purchase increases the total, so the required addition is 300 / 0.90, about CAD 333.33. Neither calculation includes spreads or lot-size constraints.

Run a check twice. Look for one November alert. Mark it read. The separate pending queue still contains the alert. In the calculator try selling one fine ounce for CAD 2,900 with CAD 20 in fees and buying at CAD 32 per ounce. The result is 90 fine ounces. No holdings change. Stop with Ctrl-C.

## Reproduce the research path

    python3 -B -m markets.demo synthetic-run

Use a new output directory. Read the [worked comparison](examples/review.md) beside comparison.json. Open its index.html. One fictional transcript mentions silver and one item is pending. January to April spans three months even with only two observations. The November proxy series has a missing comparison. None of those observations supplies CAD spot prices.

For a trusted, authorized workbook only, run the following with a new CSV path after confirming the [column mapping](docs/contracts.md).

    python3 -B -m markets.demo input.xlsx monthly.csv

## Verify

    npm run typecheck
    node --test lib/bullion/engine.test.ts
    python3 -B -m unittest discover -s markets
    node build.mjs

The last command bundles and runs checks, including the HTTP test and the cross-language example. Run npm run typecheck for the strict TypeScript check. The bundled checks do not exercise a real browser. For a focused check run node build.mjs checks/delivery.ts. Compare the two thresholds with node build.mjs checks/boundary.ts.

## Optional browser regression

Use an existing installation of Python Playwright and Chrome. On macOS the default Chrome location is used. Elsewhere set CHROME_BIN to the installed executable. The check uses a temporary browser context, two tabs and only the local example.

    node build.mjs examples/browser.ts

Check that the holdings table can scroll sideways without widening the whole page. The test also exercises conflict handling, repeated reviews, the calculator and a fictional export.

## Design and limits

[Architecture](docs/architecture.md) · [Decisions](docs/decisions/index.md) · [Contracts](docs/contracts.md) · [Recovery](runbooks/local.md) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md)

Historical band crossings describe states, with no execution prices, returns or forecasting evidence. An indexed mention needs independent verification. The browser sandbox has no multi-user authentication, phone synchronization, scheduled service, live feed or investment recommendations. Binary media, model weights and third-party datasets are excluded.

## Inspect the decisions

[Browse the diagnostic guide](docs/diagnostics/index.md). Each phase pairs a working example with a counterexample. Diagnostics print only fictional inputs or derived states.
