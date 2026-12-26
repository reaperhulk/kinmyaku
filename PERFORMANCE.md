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
| Pictures in memory near one place | 100 MB | 100 MB |

- **Layers** cost the most graphics time, because every covered pixel is worked out again. Cut a large part close to its
  shape, and prefer several small parts over one large part that is mostly empty.
- **Memory** follows the rows of a set's picture, which is 2,048 pixels wide and at most 8,192 high, which is all the simulator takes. `Art/world/pack.py` cuts
  every part close to what is printed on it, and a hollow one into up to four pieces, then packs the pieces tightly. So empty
  paper inside a part costs little, and ink is what counts. The pieces of a part are still one instance and no extra work for
  the processor. Parts that bend stay in one piece, and parts that turn are only cut where there is no ink.
- A set that is only ever seen small belongs in `HALVED` in `pack.py`, as the stamps do.
- **Flourishes** are light, air and small moments that the game is whole without. `scenery.flourishes` says which are shown, and
  `Flourishes.swift` explains each. The report also writes what each one adds where it adds the most. Without any of them, their
  two sets need not be in memory.
- Before raising a limit, write here why, and what it cost on a phone.

What the app itself takes, with times and memory on real devices, is in `App/PERFORMANCE.md`.
