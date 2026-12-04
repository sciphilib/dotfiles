;;; keys-config.el --- Quick reference for interactive commands -*- lexical-binding: t; -*-

(defun keys ()
  "Show active bindings with frequently used project commands first."
  (interactive)
  (describe-bindings)
  (with-current-buffer "*Help*"
    (let ((inhibit-read-only t))
      (goto-char (point-min))
      (insert (propertize "Frequently used commands\n" 'face 'bold)
              "\nSearch project contents   C-c p g  (also C-x p g)\n"
              "Find a project file       C-c p f  (also C-x p f)\n"
              "\nUse C-u before a project search to pick a different directory.\n"
              "In content search: M-. previews the match, C-c C-o exports results.\n"
              "C-s searches for the symbol at point; press it again for the next match.\n"
              "C-x u opens Kitty in the current file's directory.\n\n"
              (propertize "Local Git diff\n" 'face 'bold)
              "\nIn source files: green marks additions, blue marks edits, and a red − marks deletions.\n"
              "M-p / M-n move to the previous / next hunk.\n"
              "C-c d shows saved changes against HEAD, including untracked files.\n"
              "C-u C-c d shows only staged changes.\n"
              "In the diff: n / p move between hunks, RET opens the source,\n"
              "g refreshes the diff, and q closes it.\n\n")
      (insert (propertize "All active keybindings\n\n" 'face 'bold))
      (goto-char (point-min)))))

(provide 'keys-config)
;;; keys-config.el ends here
