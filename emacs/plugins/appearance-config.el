;;; appearance-config.el --- Frames, theme, font, and whitespace -*- lexical-binding: t; -*-

(require 'whitespace)

;;; Frames and theme

(add-to-list 'custom-theme-load-path
             (expand-file-name "themes" user-emacs-directory))

;; Let yabai fill the tile exactly, rather than rounding to character cells.
(setq frame-resize-pixelwise t
      window-resize-pixelwise t)

(dolist (mode '(menu-bar-mode tool-bar-mode scroll-bar-mode))
  (when (fboundp mode)
    (funcall mode -1)))

(load-theme 'gruber-darker t)

;; Same font as kitty (kitty.conf: font_family Iosevka, font_size 12.0).
;; :height is in 1/10 pt, so 120 = 12pt.
(when (find-font (font-spec :family "Iosevka"))
  (set-face-attribute 'default nil :family "Iosevka" :height 120)
  (add-to-list 'default-frame-alist '(font . "Iosevka-12")))

;; Use Command for M- bindings; Option retains native macOS character input.
(when (eq system-type 'darwin)
  (setq ns-command-modifier 'meta
        ns-alternate-modifier nil)
  ;; Like kitty's hide_window_decorations: no titlebar or traffic-light buttons.
  (add-to-list 'default-frame-alist '(undecorated . t))
  (dolist (frame (frame-list))
    (when (display-graphic-p frame)
      (modify-frame-parameters frame '((undecorated . t))))))

;;; Whitespace markers

(defun my-subtle-whitespace ()
  "Show spaces and tabs without background shading or newline marks."
  (setq-local whitespace-style '(face tabs spaces space-mark tab-mark)
              whitespace-space-regexp "\\( +\\)"
              whitespace-display-mappings '((space-mark 32 [183] [46])
                                            (tab-mark 9 [8250 9] [62 9])))
  (whitespace-mode 1))

(dolist (face '(whitespace-space whitespace-tab))
  (set-face-attribute face nil :foreground "#454545" :background 'unspecified))

(add-hook 'prog-mode-hook #'my-subtle-whitespace)
(add-hook 'text-mode-hook #'my-subtle-whitespace)

(provide 'appearance-config)
;;; appearance-config.el ends here
