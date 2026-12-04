;;; init.el --- Load the Emacs configuration modules -*- lexical-binding: t; -*-

(add-to-list 'load-path (expand-file-name "plugins" user-emacs-directory))

;; Startup and editor defaults.
(require 'startup-config)
(require 'appearance-config)
(require 'editor-config)
(require 'terminal-config)

;; Minibuffer, projects, and development tools.
(require 'vertico-config)
(require 'project-config)
(require 'devbox-config)
(require 'dev-config)
(require 'git-diff-config)
(require 'completion-config)
(require 'search-config)

;; Text formats and help.
(require 'text-config)
(require 'textile-config)
(require 'keys-config)

(load custom-file t)

;;; init.el ends here
