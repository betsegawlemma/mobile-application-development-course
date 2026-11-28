# Week 3 — answers to the lecture pause questions

For the instructor. These answers are not in the speaker notes of
`slides.md`, because students can read the speaker notes before the
lecture. Ask students to write their prediction on paper (or vote by show
of hands) before you reveal the answer.

1. **What happens?** (`ListView` directly in a `Column`) — an exception:
   "Vertical viewport was given unbounded height". The `Column` gives its
   children an unbounded height, and a `ListView` tries to be as tall as
   the space it gets. Fix: `Expanded(child: ListView(...))`.
   `shrinkWrap: true` also works, but it lays out every item, so mention
   it only.
2. **What happens if I remove this `Expanded`?** (`ContactTile` with a
   long name) — overflow stripes on the right of the card, and "A
   RenderFlex overflowed by … pixels on the right" in the console. Without
   `Expanded`, the `Column` gets an unbounded width from the `Row`, so it
   is as wide as the whole name. `maxLines` and the ellipsis do nothing,
   because the text never runs out of width.
3. **Which rebuilds when the keyboard opens?** — A rebuilds, because
   `MediaQuery.of(context)` depends on every field of `MediaQueryData`,
   including `viewInsets`, which changes when the keyboard opens. B does
   not: `orientationOf` depends only on the orientation.
