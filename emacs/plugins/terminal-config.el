;;; terminal-config.el --- Kitty and Emacs shell commands -*- lexical-binding: t; -*-

(defun open-term-in-split-window ()
  "Open ansi-term below the current window."
  (interactive)
  (select-window (split-window-below))
  (ansi-term (or (getenv "SHELL") "/bin/zsh")))

(defun open-term-in-split-window-emacs ()
  "Open an Emacs shell below the current window."
  (interactive)
  (select-window (split-window-below))
  (shell))

(defun my-open-kitty ()
  "Open a separate kitty instance in the current file's directory."
  (interactive)
  (let ((directory (if buffer-file-name
                       (file-name-directory buffer-file-name)
                     default-directory)))
    (when (file-remote-p directory)
      (user-error "Kitty needs a local directory; use TRAMP's shell for remote files"))
    (make-process
     :name "open-kitty"
     :noquery t
     :buffer nil
     :command (list "/usr/bin/open" "-n" "-a" "/Applications/kitty.app"
                    "--args" "--directory" (expand-file-name directory)))))

(global-set-key (kbd "C-x u") #'my-open-kitty)
(global-set-key (kbd "C-x C-u") #'my-open-kitty)
(global-set-key (kbd "C-x C-y") #'open-term-in-split-window-emacs)

(provide 'terminal-config)
;;; terminal-config.el ends here
