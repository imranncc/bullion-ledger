# One lot across two clients

From the repository root on a Mac with Swift 6, Node 24.9 and Python 3.14, run the following command. It uses a temporary directory and requires no credentials or installed app.

    python3 -B integration/check.py

The [example](example.json) freezes the clock at 17:00 UTC on November 15, 2026. The dashboard's default silver price is CAD 30. The Apple sample uses CAD 32. The check supplies CAD 32 to both so a price difference cannot masquerade as a math error. It does not change either default.

Two half-ounce gold pieces have a combined spot value of CAD 3,000. At a CAD 2,900 bid, deduct CAD 10 per side. A CAD 32 ask purchases 90 whole ounces. Add one dollar to the entry fee. Only 89 ounces fit, with CAD 31 left. This tests whole pieces, sufficient inventory, separate fees and residual cash on exact dollar inputs. Web rounding to cents and native floating-point arithmetic can diverge for fractional cents.

| Difference between gold and silver timestamps | Web | Apple |
|---|---|---|
| 0 or 900 seconds | Accept | Accept |
| 901 or 3,600 seconds | Reject | Accept |
| 3,601 seconds | Reject | Reject |

Each client must apply its existing policy. Research records come from the Python demonstration. A caption tagged for metal content still lacks the fields of a dated CAD quote. Both clients must reject it.

The script invokes the underlying engines. It never imports a user's ledger. It checks no screen gestures, shared storage, hosted service, physical trade or remote delivery.
