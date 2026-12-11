# Local contracts

All writes require the exact loopback origin. Requests above 200,000 decoded characters fail. All tabs share the fixture identity. Bind only on a trusted machine.

| Route | Operation | Discriminator |
|---|---|---|
| /api/portfolio | GET returns portfolio, revision, updatedAt and recent alerts. PUT accepts {portfolio, revision}. | 409 means reload before editing. A new record starts with revision zero. |
| /api/market | GET reads the cache. POST requests refresh. | The normal cache lasts 15 minutes. Refresh respects a 30 second floor. The demo clock stays fixed. |
| /api/check | POST evaluates. GET reads the last check plus current pending items. | newAlerts counts inserts in that run. A lost response leaves pendingAlerts intact. |
| /api/alerts | POST {id} marks one owned alert read. | This changes the inbox only. |
| /api/check/ack | POST {ids} records existing IDs, at most 50 per call. | Exercise only as simulated confirmation. Unknown IDs are ignored. |

A holding has a unique ID, metal, name, integer quantity, positive fineOzPerUnit, optional lot costCad represented by null when unknown, acquiredOn as an empty string or ISO calendar day, and notes. See [example](../examples/lot.ts). Rules require lower < target < upper and day 1–28. Both CAD observations and the fetch time must be within the preceding 24 hours or at most five minutes ahead. Metals may differ by at most 15 minutes.

## Research

The trusted workbook contract uses shared strings, sheet2 with A = YYYY M MM without spaces, BR = gold and BT = silver, both USD per fine troy ounce. Sheet4 supplies descriptive rows. Verify the layout manually. The parser does not infer units from metadata. Only increasing monthly rows are accepted. GSR is gold divided by silver. The initial state for crossings is gold from January 2000 onward.

The prices module takes daily GLD, SLV or SPY chart timestamps paired with close arrays, or BTC-USD rows with epoch seconds and close at index four. Inputs here are synthetic USD proxies. No FX conversion, split adjustment or carry-forward is performed.

Supply a dictionary keyed by local ID with creator, title, date YYYYMMDD and optional captions (WebVTT text) or asr (timestamped strings). The index writes a new folder with JSON, HTML and text only for available transcripts. Prefer valid captions. The optional owned_audio adapter requires separately approved local model weights, soundfile, numpy and faster-whisper. It loads the full clip and never requests a model by name.

## Two different edge rules

The frequency study starts with nine units of value in gold per one in silver, then holds implied quantities fixed until a monthly observation reaches either edge. It resets at equality. In the synthetic January–March 2026 fixture, gold stays at USD 2,000 and silver moves from USD 21 to 27 and stays there. February reaches exactly 12.5%. The narrower study resets once. The wider study stays inside. The CAD monitor also stays inside at exactly 12.5% because it uses strict inequalities. No part of the study is a return calculation.


## Research replay

The standalone January–March fixture above tests the reset calculation. The joined May–July 2025 replay repeats it with two observations in June and a separate later start. Inputs and results use fictional USD prices. June is also a recorded source definition boundary. The dated series labels are context only.

The November 2026 case uses an invented USD comparison series and a separate fixed cutoff. A five-session comparison starts on the first session after the publication day. Only dates with five subsequent intervals enter the shorter comparison. An unresolved attribution survives a complete set of review notes. No source file in the example is third-party content.

The portable ledger export omits notes. It retains fictional names, weights, costs and dates. A partial processing result signals an invalid saved record. Inspect only fictional samples and stop the process to reset.
