# fzf-tab

Replaces the <kbd>TAB</kbd> completion menu with [fzf][1], using [fzf-tab][2].

Load this plugin after `completion` and `fzf`, and before plugins that wrap widgets,
such as zsh-autosuggestions or fast-syntax-highlighting.

## Requirements

Install fzf and fzf-tab with homebrew:

```sh
brew install fzf fzf-tab
```

or clone fzf-tab:

```sh
git clone https://github.com/Aloxaf/fzf-tab ~/.local/share/ggsh/fzf-tab
```

When either is missing this plugin does nothing, and the standard menu is used.

## Key bindings

- <kbd>TAB</kbd> / <kbd>Shift</kbd>+<kbd>TAB</kbd> move down / up.
- <kbd>Ctrl</kbd>+<kbd>Space</kbd> select more than one entry.
- <kbd>&lt;</kbd> / <kbd>&gt;</kbd> switch between groups.
- <kbd>/</kbd> accept the entry and continue completing, useful for deep paths.

Run `toggle-fzf-tab` to switch between fzf and the plain completion list of zsh.

## Variables

- `GGSH_FZF_TAB_DIR` directory containing `fzf-tab.zsh`, if it is not in one of the
  locations above.
- `FZF_DEFAULT_OPTS` only its `--color` options are used.

[1]: https://github.com/junegunn/fzf
[2]: https://github.com/Aloxaf/fzf-tab
