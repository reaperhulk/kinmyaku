# Performance

Kinmyaku aims for 120 frames a second on the iPhone 18 Pro Max and the Duo, which leaves 8.3 ms for each frame.

## What a view may cost

`BudgetTests.swift` checks these for both screens, held both ways. `REPORT=1 ./test.sh GameCore` writes what
everything costs now to `GameCore/.build/costs.txt`.

| | Caves and the Seam | Village |
|---|---|---|
| Parts drawn | 300 | 600 |
| Batches | 24 | 80 |
| Times the parts cover the screen | 5 | 5 |
| Pictures in memory near one place | 140 MB | 175 MB |

- **Layers** cost the most graphics time, because every covered pixel is worked out again. Cut a large part close to its
  shape, and prefer several small parts over one large part that is mostly empty.
- **Memory** follows the used rows of a set's pages, so a set may be small, but a set with much empty space inside its
  pages still pays for it. A set is 2,048 pixels wide, or 4,096 in two columns
  once it would be more than 8,192 high, which is all the simulator takes.
- Before raising a limit, write here why, and what it cost on a phone.

What the app itself takes, with times and memory on real devices, is in `App/PERFORMANCE.md`.
