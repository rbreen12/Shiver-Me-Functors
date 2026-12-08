# Authors

Weston Clark - wrc65
Ryan Breen - rmb382
Parth Mittal - pm653

# Gen AI Statement

All three of us used AI (Claude) during development: to debug code, tighten function specifications, write tests, and draft code for parts of the game, including sprite rendering, enemy behavior, weapons, game logic, the level checker, and the sound effects. The MS3 report's Gen AI section lists what each member used it for, PR by PR.

Each use was disclosed in the PR description, and we talked through AI-assisted code during review so everyone understood it. For example, Parth leaned on AI to learn raylib and fix bugs in his FPS benchmark demo ("FPS test and graphics library choice"), which we used to confirm raylib ran well above 60 fps. All three of us went through that code together so everyone could work with raylib. The benchmark is a standalone demo in `demo/` and is not part of the game itself.

How we reviewed AI-assisted work:

- AI use was noted in each PR description.
- We discussed AI-assisted code in review to make sure the author understood it.
- Whoever used AI to learn something new brought the rest of the team up to speed.
- Expected test results came from the specification or from examples worked out by hand, not from the AI.
