;;; startup-config.el --- Packages, process environment, and state files -*- lexical-binding: t; -*-

;;; Packages and session defaults

(require 'package)
(setq package-user-dir (expand-file-name "elpa" user-emacs-directory))
(setq package-archives '(("gnu" . "https://elpa.gnu.org/packages/")
                         ("nongnu" . "https://elpa.nongnu.org/nongnu/")))
(package-initialize)
;; Installation is explicit: scripts/install-packages.py, never at startup.
(setq package-selected-packages
      '(vertico cape consult embark embark-consult markdown-mode diff-hl))

(setq custom-file (expand-file-name "custom.el" user-emacs-directory)
      inhibit-startup-screen t
      gc-cons-threshold (* 16 1024 1024))

;;; PATH for Finder-launched Emacs

(dolist (dir (reverse (list (expand-file-name "~/.local/bin")
                             "/opt/homebrew/bin" "/opt/homebrew/opt/llvm/bin"
                             "/usr/bin" "/bin" "/usr/sbin" "/sbin")))
  (when (file-directory-p dir)
    (setq exec-path (cons dir (delete dir exec-path)))
    (let ((paths (split-string (or (getenv "PATH") "") path-separator t)))
      (setenv "PATH" (mapconcat #'identity
                                 (delete-dups (cons dir paths))
                                 path-separator)))))

;;; Backups and auto-saves

(let ((backup (expand-file-name "var/backups/" user-emacs-directory))
      (autosave (expand-file-name "var/auto-save/" user-emacs-directory)))
  (make-directory backup t)
  (make-directory autosave t)
  (setq backup-directory-alist `(("." . ,backup))
        auto-save-file-name-transforms `((".*" ,autosave t))
        auto-save-list-file-prefix (expand-file-name ".saves-" autosave)
        backup-by-copying t
        version-control t
        delete-old-versions t
        kept-new-versions 6
        kept-old-versions 2
        make-backup-files t
        auto-save-default t))

(provide 'startup-config)
;;; startup-config.el ends here
