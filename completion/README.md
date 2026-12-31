# Completion

Loads and configures <kbd>TAB</kbd> completion.

Load this plugin before plugins that call `compdef`, such as `kubectl`, unless the
`compdef-queue` plugin is loaded first. Directories holding completion functions must
be added to `fpath` before this plugin is loaded.

Matching ignores case, also for partial words and substrings: both `f-b` and `bar`
complete to `Foo-Bar`.

The completion dump is rebuilt when it is older than 20 hours, or when a
directory in `fpath` has been added, removed or changed. Insecure directories are
reported only then.

## Additional completions

To add the completions of the [zsh-completions][2] project, load it before this plugin,
for instance with [ggloader][3]:

```sh
ggl bundle 'zsh-users/zsh-completions'
ggl bundle 'gigitsu/ggsh/completion'
```

Without a plugin manager, add the directory holding its functions to `fpath`:

```sh
fpath+=(/path/to/zsh-completions/src)
```

## Aliases

When completing a command name, aliases are listed one per line along with what
they expand to:

```
gfc   -- git clone
gfcr  -- git clone --recurse-submodules
```

Expansions longer than the terminal width are truncated.

## Key bindings

- <kbd>Shift</kbd>+<kbd>TAB</kbd> move backwards through the completion menu.

## Options

- `COMPLETE_IN_WORD` complete from both ends of a word.
- `ALWAYS_TO_END` move cursor to the end of a completed word.
- `PATH_DIRS` perform path search even on command names with slashes.
- `AUTO_MENU` show completion menu on a successive <kbd>TAB</kbd> press.
- `AUTO_LIST` automatically list choices on ambiguous completion.
- `AUTO_PARAM_SLASH` if completed parameter is a directory, add a trailing slash (`/`).
- `EXTENDED_GLOB` needed for file modification glob modifiers with _compinit_.

The following options are disabled:

- `MENU_COMPLETE` autoselect the first completion entry.
- `FLOW_CONTROL` enable start/stop characters in shell editor.
- `NOMATCH` report an error when a pattern has no matches; it is passed as it is
  instead, so that `git show HEAD^` works.

## Hosts and users

Hosts are read from `known_hosts`, `/etc/hosts` and `~/.ssh/config`; files that the
latter includes are not read. System users are offered only when nothing else matches.

## Variables

- `LS_COLORS` used by default for Zsh [standard style][1] 'list-colors'.

[1]: https://zsh.sourceforge.net/Doc/Release/Completion-System.html#Standard-Styles
[2]: https://github.com/zsh-users/zsh-completions
[3]: https://github.com/Gigitsu/ggloader
