# emacs

Config for GNU Emacs 31 on macOS (`emacs-plus@31`).

`init.el` loads feature modules from `plugins/` and applies local `custom.el` last.

| Module | Responsibility |
| --- | --- |
| `startup-config.el` | Package setup, PATH, backups and auto-saves |
| `appearance-config.el` | Theme, frames, font and whitespace markers |
| `editor-config.el`, `keys-config.el` | Editing defaults, navigation, and the `M-x keys` quick reference |
| `terminal-config.el` | Kitty integration and Emacs shells |
| `project-config.el`, `search-config.el` | Project keymap, compilation, and ripgrep/Consult search |
| `dev-config.el` | EditorConfig, C/C++ and Python tools, and manual Eglot startup |
| `vertico-config.el`, `completion-config.el` | Minibuffer history/completion and in-buffer completion |
| `git-diff-config.el` | Local Git diffs and inline change highlighting |
| `text-config.el`, `textile-config.el` | Plain text completion, Markdown, and Redmine Textile |

Other files:

- `themes/gruber-darker-theme.el` — [Gruber Darker](https://github.com/rexim/gruber-darker-theme) (MIT)
- `dictionaries/russian.txt` — word list for completion in text files
- `scripts/install-packages.py` — installs pinned package versions into `elpa/`

## Install

```sh
brew install d12frosted/emacs-plus/emacs-plus@31 ripgrep
pipx install basedpyright ruff   # optional: Python LSP and formatter
brew install pandoc              # optional: Textile preview
ln -sfn "$PWD" ~/.config/emacs
python3 scripts/install-packages.py /opt/homebrew/opt/emacs-plus@31/bin/emacs
```

Packages are installed only by the script, never at startup.
LSP servers start manually (`C-c e s`). Use `M-x keys` for the shortcut list.

## Textile

`.textile` files open in a local major mode for Redmine Textile.
Use `C-c C-p` to toggle the preview (requires Pandoc and Emacs with libxml2).

## Git diff

- Open files tracked by Git show changes against `HEAD`, including unsaved edits:
  green background for additions, blue for edits, and a red `−` where lines were deleted.
  Use `M-p` / `M-n` to move to the previous / next hunk.
- `C-c d` shows saved changes against `HEAD` across the repository, including
  new untracked files that Git does not ignore.
- `C-u C-c d` shows only staged changes.
- In the diff: `n` / `p` move between hunks, `RET` opens the source, and `g` refreshes.

Untracked files are not highlighted. The separate diff buffer uses GitHub Dark
colors and does not include unsaved edits.

## SSH projects (TRAMP)

`M-x devbox-open` prompts for an SSH host or alias, optional user and project
path. After the directory opens, Emacs remembers the destination in local
`custom.el` (ignored by Git). Run `C-u M-x devbox-open` to replace it.
Configure ports and keys in `~/.ssh/config`; this command does not store passwords.

`C-c d` and `C-u C-c d` also work in SSH project buffers. Git and Bash run on
the remote host and stream the patch asynchronously. Press `g` to refresh.
Saved changes in tracked SSH files are also highlighted; live highlighting
as you type is local-only. In the repository diff, press `RET` on a changed
line of a `.patch` or `.diff` to open the patch file itself at that line.
