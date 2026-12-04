;;; project-config.el --- Project root, command map, and compilation -*- lexical-binding: t; -*-

(require 'ansi-color)
(require 'compile)
(require 'project)

(setq compilation-scroll-output 'first-error)
(add-hook 'compilation-filter-hook #'ansi-color-compilation-filter)

(defun my-project-root ()
  "Return project root, or the current directory."
  (if-let* ((project (project-current nil)))
      (project-root project)
    default-directory))

(defun my-project-compile ()
  "Run a prompted compile command at the project root."
  (interactive)
  (let ((default-directory (my-project-root)))
    (call-interactively #'compile)))

(defvar my-project-map project-prefix-map
  "Shared keymap for project commands.")
(global-set-key (kbd "C-c p") my-project-map)
(global-set-key (kbd "C-c c") #'my-project-compile)
(global-set-key (kbd "C-c r") #'recompile)

(provide 'project-config)
;;; project-config.el ends here
