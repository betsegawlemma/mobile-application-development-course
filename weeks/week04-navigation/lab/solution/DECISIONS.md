# Settings: two decisions (example answer for lab 4, Task 8)

This is one good answer, not the only one. See `EXIT_TASK.md`, "Task 8".

1. **The user opens Settings from the drawer.** The drawer belongs to the
   shell, so it is there on every tab, and Settings is a secondary
   destination that users open rarely; the bottom bar is for the three to
   five main sections, and a tab there would keep the bar visible.
2. **The Settings route is on the root navigator** (a `GoRoute` outside
   the `StatefulShellRoute`), because only a route above the shell hides
   the bottom bar; it is opened with `context.push`, so that back returns
   to the tab the user came from.
