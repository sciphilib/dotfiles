;;; editor-config.el --- Editing defaults and general navigation -*- lexical-binding: t; -*-

(require 'isearch)
(require 'thingatpt)

(setq-default indent-tabs-mode nil tab-width 4)
(setq display-line-numbers-type 'relative)
(add-hook 'prog-mode-hook #'display-line-numbers-mode)
(add-hook 'prog-mode-hook #'eldoc-mode)
(add-hook 'prog-mode-hook #'show-paren-local-mode)

(defun my-isearch-forward-at-point (regexp)
  "Start incremental search with the symbol under point.
On whitespace start an empty search.  With a prefix, use ordinary regexp search."
  (interactive "P")
  (let ((word (and (not regexp)
                   (looking-at-p "\\(?:\\sw\\|\\s_\\)")
                   (thing-at-point 'symbol t))))
    (isearch-forward regexp t)
    (when word
      (isearch-yank-string word))))

(global-set-key (kbd "C-s") #'my-isearch-forward-at-point)
(global-set-key (kbd "C-x C-b") #'ibuffer)
(global-set-key (kbd "C-c a") #'beginning-of-buffer)
(global-set-key (kbd "C-c z") #'end-of-buffer)

(provide 'editor-config)
;;; editor-config.el ends here
