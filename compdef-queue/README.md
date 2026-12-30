# compdef-queue

Lets other plugins call `compdef` before the `completion` plugin is loaded. The calls
are recorded, and the `completion` plugin replays them once `compinit` has run.

Load this plugin first. Plugins using `compdef` can then be loaded either before or
after `completion`; without it, they must be loaded after.
