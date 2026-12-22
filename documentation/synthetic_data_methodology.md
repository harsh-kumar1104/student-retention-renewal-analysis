# How the synthetic data was made

Code: [`python/01_generate_dataset.py`](../python/01_generate_dataset.py). Fixed seed, so every run gives the same files.

## Principle

Each student is simulated lesson by lesson. Renewal rates, survival curves, unused lessons and the misleading tutor-change figure all come out of those histories.

## Steps

1. **Joining.** New students grow about 2% a month with a school-year pattern.
2. **First lesson.** Some families choose a later date. Others wait for a tutor. The second group and its waiting time grow as demand grows.
3. **Weekly lessons.** Each student has a pace. Lessons are completed, cancelled or missed.
4. **Events.** Tutor changes and support tickets can happen at any lesson.
5. **Stopping early.** After each lesson there is a small chance of stopping. It rises after a long wait, a slow ticket or recent missed lessons.
6. **Buying again.** When a package runs out, the student decides. A long wait, few early lessons, slow tickets and a finished exam lower the chance.
7. **Mess.** Defects common in real exports are added and counted.

## Built in, and emerged

| Built in | Emerged |
|---|---|
| Waiting for a tutor lowers renewal more than choosing a later date | How much of the fall it explains |
| Three early lessons raise renewal | The shape of the curve |
| A late tutor replacement has a small negative effect | The false positive effect in the naive comparison |
| Each student has a hidden level of motivation | How well a simple score can do |

Because some effects were built in, finding them is not a discovery about real students. The value is in the method. One example: the generator gives tutor changes a small negative effect, the naive query shows a large positive one, and the fair comparison shows no clear effect because the sample is small. A real analyst faces exactly that.
