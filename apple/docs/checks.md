# Apple checks

Run the named tests from the Apple package. All prices, lots and orders in this demonstration are fictional.

## Core

- [Introduce the Swift ledger and validate physical pieces](cases/001.md)
- [Separate dated resale coverage from rotation eligibility](cases/002.md)
- [Decode CAD reference rates and find missing UTC days](cases/003.md)
- [Reconcile legacy gross purchases with confirmed credits](cases/004.md)
- [Validate quote identity and market clocks before use](cases/005.md)
- [Exercise two-sided fees and limited stock in both directions](cases/006.md)
- [Establish a fresh baseline when a ratio watch changes](cases/007.md)
- [Separate review day, cooldown and executable opportunities](cases/008.md)
- [Preserve corruption evidence while restoring the prior state](cases/009.md)
- [Reject invalid imports and unsafe export destinations](cases/010.md)
- [Test refresh throttling and simulated delivery offline](cases/011.md)

## ProductCatalog

- [Migrate older lots without copying private purchase fields](cases/012.md)
- [Keep missing metal prices outside reported losses](cases/013.md)

## DecisionMonitor

- [Evaluate a cash contribution independently of automation](cases/014.md)
- [Constrain rotations by reversal cost and allocation overshoot](cases/015.md)
- [Inject review assumptions and require complete scenario prices](cases/016.md)

## MarketExplorer

- [Decode elapsed closes and match copper to dated FX](cases/017.md)
- [Reject malformed monthly workbooks before decoding prices](cases/018.md)

## Physical intake

- [Introduce offline review fixtures and reject blank lot labels](cases/019.md)
- [Enforce the label limit on composed characters](cases/020.md)
- [Prevent unbounded piece multiplication](cases/021.md)
- [Reject an infinite gross mass before valuation](cases/022.md)
- [Keep unknown purity distinct from a zero yield](cases/023.md)
- [Prevent a fine fraction above one](cases/024.md)
- [Require a timestamp for a private ask](cases/025.md)
- [Validate the bid independently of a usable ask](cases/026.md)
- [Reject an invalid acquisition clock](cases/027.md)
- [Bound pasted notes before serialization](cases/028.md)

## Units and attribution

- [Reconcile one kilogram against its gram equivalent](cases/029.md)
- [Distinguish ordinary ounces from troy ounces](cases/030.md)
- [Convert a pound before valuing copper](cases/031.md)
- [Avoid a second purity haircut on fine weights](cases/032.md)
- [Treat an absent fine flag as gross weight](cases/033.md)
- [Keep platinum outside the strategy denominator](cases/034.md)
- [Keep all-copper allocation undefined](cases/035.md)
- [Distinguish an empty position from a missing quote](cases/036.md)
- [Exclude unknown basis from comparable gains](cases/037.md)
- [Treat an explicit zero cost as covered](cases/038.md)

## Reward reconciliation

- [Keep a missing receipt out of reward estimates](cases/039.md)
- [Require both legacy markers before inferring a reward](cases/040.md)
- [Honor an explicit opt-out over legacy notes](cases/041.md)
- [Round half a cent in decimal arithmetic](cases/042.md)
- [Allow a fully excluded subtotal](cases/043.md)
- [Stop a reward estimate above the modeled cap](cases/044.md)
- [Disallow a subtotal greater than the lot cost](cases/045.md)
- [Require cents for reconciled credits](cases/046.md)
- [Keep a confirmed credit from making cost negative](cases/047.md)
- [Reject credits left over after a policy change](cases/048.md)

## Time and price integrity

- [Accept aligned observations at the inclusive age limit](cases/049.md)
- [Reject a stale fetch with fresh metal timestamps](cases/050.md)
- [Permit the exact clock allowance](cases/051.md)
- [Reject a clock ahead of the allowed drift](cases/052.md)
- [Keep the one-hour pair boundary inclusive](cases/053.md)
- [Suspend a ratio across incompatible market hours](cases/054.md)
- [Reject a platinum price without observation time](cases/055.md)
- [Reject an orphan copper timestamp](cases/056.md)
- [Block a nonfinite denominator](cases/057.md)

## Private resale

- [Exclude ask-only lots from resale coverage](cases/058.md)
- [Count expired bids separately from missing bids](cases/059.md)
- [Preserve valid proceeds without matching spot](cases/060.md)
- [Compare a bid against its own metal clock](cases/061.md)
- [Scale the bid discount by fine content](cases/062.md)

## Trade execution

- [Match the web example after both fees](cases/063.md)
- [Keep change after whole-piece rounding](cases/064.md)
- [Respect the available piece count before spending](cases/065.md)
- [Account for fine content in purchase capacity](cases/066.md)
- [Apply the trade floor to the smaller purchase leg](cases/067.md)
- [Do not sell a removed holding](cases/068.md)
- [Stop before turning overflow into a purchase count](cases/069.md)
- [Distinguish a future dealer offer from fresh spot](cases/070.md)
- [Include unspent change in the mark-to-market effect](cases/071.md)

## Alert rules

- [Prevent the reset zone from spanning both limits](cases/072.md)
- [Reject a reset distance equal to the upper limit](cases/073.md)
- [Permit a lower-only watch](cases/074.md)
- [Reject a missing watch direction](cases/075.md)
- [Reject infinite rearm distance](cases/076.md)
- [Clear old crossing state when the rule changes](cases/077.md)
- [Keep a baseline through unrelated calendar edits](cases/078.md)

## Restore boundaries

- [Guard the monthly key against an impossible month](cases/079.md)
- [Keep review days valid in every February](cases/080.md)
- [Require a strict lower allocation boundary](cases/081.md)
- [Disallow a negative trade minimum](cases/082.md)
- [Enforce the history bound on otherwise valid quotes](cases/083.md)
- [Inspect a malformed quote buried in history](cases/084.md)
- [Reject a repeated semantic event with a new identity](cases/085.md)
- [Require a parent event for every queued item](cases/086.md)
- [Prevent two delivery records for one event](cases/087.md)
- [Stop a corrupted retry count at import](cases/088.md)

## Compatibility

- [Allow legacy writers for simple troy lots](cases/089.md)
- [Require catalog support for extra metals](cases/090.md)
- [Preserve explicit gross weight metadata](cases/091.md)
- [Protect nonlegacy mass units](cases/092.md)
- [Recognize manufacturer metadata without a product list](cases/093.md)
- [Give reward fields precedence over catalog metadata](cases/094.md)
- [Stop a downgrade that strips reward metadata](cases/095.md)
- [Refuse an unsupported future writer](cases/096.md)

## Conflict resolution

- [Ignore quote-only changes during reconciliation](cases/097.md)
- [Pull a sole remote edit](cases/098.md)
- [Push a sole local rule edit](cases/099.md)
- [Surface divergent edits on both sides](cases/100.md)
- [Require first-use review with no common ancestor](cases/101.md)
- [Converge independently identical changes](cases/102.md)
- [Reject a stale preview after a remote edit](cases/103.md)
- [Protect local drafts during confirmation](cases/104.md)
- [Keep fresh monitor values through a confirmed pull](cases/105.md)
- [Roll back a malformed incoming snapshot](cases/106.md)
- [Preserve the receiving outbox during replacement](cases/107.md)

## Local alert consent

- [Admit an event created at opt-in](cases/108.md)
- [Keep pre-consent events out of the queue](cases/109.md)
- [Require explicit device permission](cases/110.md)
- [Stop selecting events after consent is withdrawn](cases/111.md)
- [Suppress stale results after a failed refresh](cases/112.md)
- [Honor disabled rules before delivery](cases/113.md)
- [Suppress events without market data](cases/114.md)
- [Do not redeliver simulated alerts](cases/115.md)
- [Drop events at the full-day boundary](cases/116.md)
- [Quarantine future delivery times](cases/117.md)

## Widget snapshot

- [Avoid a refresh inside the cache interval](cases/118.md)
- [Expire the cache at fifteen minutes](cases/119.md)
- [Bypass cache reuse on clock rollback](cases/120.md)
- [Keep a stale metal out of the ratio face](cases/121.md)
- [Distinguish an empty cache from a stale pair](cases/122.md)

## Chart sampling

- [Intersect gold and silver closes by timestamp](cases/123.md)
- [Compute the ratio from matched closes](cases/124.md)
- [Refuse a zero close in the ratio denominator](cases/125.md)
- [Prefer sampled closes over the spot fallback](cases/126.md)
- [Retain sparse spot data when closes are absent](cases/127.md)
- [Split an intraday outage longer than one hour](cases/128.md)
- [Keep an exact one-hour gap connected](cases/129.md)
- [Clip closes beyond the requested day](cases/130.md)
- [Prevent future closes from entering a historical window](cases/131.md)
- [Keep monthly windows free of daily samples](cases/132.md)
- [Preserve the source kind of monthly averages](cases/133.md)
- [Omit a missing supplemental series](cases/134.md)
- [Date a ratio by its older leg](cases/135.md)
- [Convert normalized copper back to pounds on display](cases/136.md)

## Candle reconstruction

- [Order the opening sample by time instead of price](cases/137.md)
- [Retain an interior high and low](cases/138.md)
- [Keep the last elapsed sample as the close](cases/139.md)
- [Skip empty hours between observed buckets](cases/140.md)
- [Separate the exact UTC hour from the prior bucket](cases/141.md)
- [Filter nonfinite samples before finding extrema](cases/142.md)
- [Exclude an unfinished future observation](cases/143.md)
- [Leave unsupported demo instruments empty](cases/144.md)
- [Keep the silver chart on its own price scale](cases/145.md)

## Stress scenarios

- [Distinguish a complete loss from missing prices](cases/146.md)
- [Reject shocks that imply a negative spot price](cases/147.md)
- [Preserve the unshocked baseline beside the projection](cases/148.md)
- [Reject nonfinite portfolio projections](cases/149.md)
- [Keep the available budget separate from entry fees](cases/150.md)
- [Reject an impossible full return spread](cases/151.md)
- [Guard the contribution denominator](cases/152.md)

## Confirmation flow

- [Stop confirmation without a preview](cases/153.md)
- [Apply an unchanged preview](cases/154.md)
- [Require another review after a late remote edit](cases/155.md)
- [Preserve a new local edit during a pending pull](cases/156.md)
- [Consume a confirmation after success](cases/157.md)
- [Recover from conflict through a fresh comparison](cases/158.md)

## Apple targets

- [Run the fictional ledger and conflict exercise in SwiftUI](cases/159.md)
- [Embed the sample ratio widget in an unsigned phone build](cases/160.md)
