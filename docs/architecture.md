# How data moves

    React dashboard → loopback handler → portfolio revision → SQLite in memory
                                   ↘ paired CAD fixture → freshness → evaluation
                                                        ↘ monthly alert → pending → receipt
    USD workbook → validated rows → crossings and yearly ranges
    Dated proxy payloads → UTC alignment with missing observations
    Authorized item IDs → captions or local ASR → transcript and HTML index

Only the first two lines share storage with the alert queue. The Python tools have no database handle. Their outputs can be inspected alongside the dashboard. A missing CAD pair always suspends evaluation.

The engine owns validation, fine-ounce arithmetic and the Toronto calendar. The adapter owns symbol and currency validation. The store handles optimistic writes, cache age and alert uniqueness. A single sandbox identity replaces hosted sign-in. Stopping the process discards every server record. This trades durability for a repeatable demonstration.

The local evidence reader pins the support files for every reviewed item. A claim can stay unresolved even after a note exists. The synthetic replay writes a study and a review case into comparison.json in a fresh folder. It never calls a ledger route.

A portfolio revision protects edits from a stale tab. A monthly primary key protects creation from a repeated check. A delivery record answers a different question. A process could still fail after an external recipient accepted an alert and before acknowledgment. Any future delivery system needs recipient-side idempotency using the same ID.

The research tools assume trusted small inputs. They hold workbook XML and decoded samples in memory. Time alignment is by UTC date, without calendar adjustment for market holidays. Annual extrema cover observed months only.
