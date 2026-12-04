;;; textile-config.el --- Minimal Redmine-flavoured Textile highlighting -*- lexical-binding: t; -*-
;; textile-mode is only on MELPA, so this is a small local replacement:
;; plain source with font-lock, no rendering.
(require 'cl-lib)
(require 'dom)
(require 'font-lock)
(require 'shr)
(require 'subr-x)

;;; Syntax highlighting

(defvar font-lock-beg)
(defvar font-lock-end)

(defgroup my-textile nil "Minimal Textile highlighting." :group 'text)
(defface my-textile-heading '((t :inherit (bold font-lock-function-name-face)))
  "Headings h1.-h6." :group 'my-textile)
(defface my-textile-markup '((t :inherit font-lock-keyword-face))
  "Block signatures, list bullets, attributes." :group 'my-textile)
(defface my-textile-table '((t :inherit font-lock-builtin-face))
  "Table pipes and cell attributes." :group 'my-textile)
(defface my-textile-code '((t :inherit font-lock-string-face))
  "Inline code and <pre> blocks." :group 'my-textile)
(defface my-textile-link '((t :inherit link))
  "Links, images, wiki links." :group 'my-textile)
(defface my-textile-ref '((t :inherit font-lock-constant-face))
  "Redmine references: #123, r123, commit:abc." :group 'my-textile)

(defconst my-textile--attrs
  "\\(?:[<>=]\\|<>\\|([^)\n]*)\\|{[^}\n]*}\\|\\[[^]\n]*\\]\\)*"
  "Optional Textile block attributes: alignment, (class), {style}, [lang].")

(defun my-textile--match-pre (limit)
  "Match a <pre>...</pre> block starting before LIMIT."
  (when (re-search-forward "<pre\\b[^>]*>" limit t)
    (let ((beg (match-beginning 0)))
      (set-match-data (list beg (if (re-search-forward "</pre>" nil t)
                                    (point)
                                  (point-max))))
      t)))

(defun my-textile--extend-region ()
  "Extend the font-lock region so <pre> blocks are fontified as a whole."
  (let ((beg font-lock-beg)
        (end font-lock-end))
    (save-excursion
      (goto-char font-lock-beg)
      (when (and (re-search-backward "<pre\\b\\|</pre>" nil t)
                 (looking-at-p "<pre"))
        (setq font-lock-beg (min font-lock-beg (line-beginning-position))))
      (goto-char font-lock-end)
      (when (and (re-search-forward "</pre>\\|<pre\\b" nil t)
                 (equal (match-string 0) "</pre>"))
        (setq font-lock-end (max font-lock-end (point)))))
    (or (/= beg font-lock-beg) (/= end font-lock-end))))

(defun my-textile--outside-code (regexp)
  "Return a font-lock matcher for REGEXP that skips text inside code."
  (lambda (limit)
    (let (found)
      (while (and (not found) (re-search-forward regexp limit t))
        (unless (eq (get-text-property (match-beginning 0) 'face) 'my-textile-code)
          (setq found t)))
      found)))

(defconst my-textile-font-lock-keywords
  `(;; Code blocks first, so nothing inside them is highlighted further.
    (my-textile--match-pre 0 'my-textile-code t)
    ("^###\\..*$" 0 'font-lock-comment-face t)
    ;; h1. Heading
    (,(concat "^\\(h[1-6]" my-textile--attrs "\\.\\)[ \t]+\\(.*\\)$")
     (1 'my-textile-markup) (2 'my-textile-heading))
    ;; bc. bq. p. pre. fn1. ...
    (,(concat "^\\(?:bc\\|bq\\|p\\|pre\\|notextile\\|fn[0-9]+\\)" my-textile--attrs "\\.\\.?[ \t]")
     0 'my-textile-markup)
    ("^bc\\.\\.?[ \t]+\\(.*\\)$" 1 'my-textile-code)
    ;; table{...}. and row attributes
    ("^table[^.\n]*\\.[ \t]*$" 0 'my-textile-table)
    ;; Table rows: every pipe, cell attributes (_. <. /2. \3. {..}.), header cells.
    ("^[ \t]*\\(?:[^|\n]*\\. \\)?|"
     ("|\\(\\(?:[_<>=^~]\\|[/\\][0-9]+\\|{[^}\n]*}\\|([^)\n]*)\\)+\\. \\)?"
      (beginning-of-line) nil
      (0 'my-textile-table)))
    ("|_\\.[ \t]*\\([^|\n]*\\)" 1 'bold prepend)
    ;; Lists: * bullet, # numbered, nested **, ##
    ("^\\([*#]+\\)[ \t]" 1 'my-textile-markup)
    ;; Inline code @code@ and HTML-ish tags
    ("\\(?:^\\|[^[:alnum:]]\\)\\(@[^@\n]+@\\)" 1 'my-textile-code)
    ("</?[a-zA-Z][^>\n]*>" 0 'font-lock-preprocessor-face)
    ;; Redmine macros {{toc}}, {{collapse(...)}}
    ("{{[^}\n]*}}" 0 'font-lock-preprocessor-face)
    ;; Links: "text":url, bare URLs, [[Wiki]], !image.png!
    ("\"[^\"\n]+\":[^][:space:]<>\"]+" 0 'my-textile-link)
    ("\\<https?://[^][:space:]<>\"]+" 0 'my-textile-link)
    ("\\[\\[[^]\n]+\\]\\]" 0 'my-textile-link)
    ("\\(?:^\\|[[:space:]]\\)\\(![^[:space:]!][^!\n]*!\\)" 1 'my-textile-link)
    ;; Redmine references
    ("\\(?:^\\|[^[:alnum:]&]\\)\\(##?[0-9]+\\(?:#note-[0-9]+\\)?\\)" 1 'my-textile-ref)
    ("\\_<\\(?:r[0-9]+\\|commit:[^[:space:]]+\\|\\(?:attachment\\|document\\|version\\|project\\|user\\|source\\|export\\)#?:[^[:space:]]+\\)"
     0 'my-textile-ref)
    ;; Phrase modifiers: *bold* **b** _italic_ __i__ -deleted- +inserted+
    (,(my-textile--outside-code
       "\\(?:^\\|[^[:alnum:]*|]\\)\\(\\*\\*?[^*|[:space:]]\\(?:[^*|\n]*[^*|[:space:]]\\)?\\*\\*?\\)")
     1 'bold prepend)
    (,(my-textile--outside-code
       "\\(?:^\\|[^[:alnum:]_|]\\)\\(__?[^_.|[:space:]]\\(?:[^_|\n]*[^_|[:space:]]\\)?__?\\)")
     1 'italic prepend)
    (,(my-textile--outside-code
       "\\(?:^\\|[[:space:](]\\)\\(-[^-[:space:]]\\(?:[^-|\n]*[^-[:space:]]\\)?-\\)\\(?:$\\|[[:space:][:punct:]]\\)")
     1 'font-lock-comment-face prepend)
    (,(my-textile--outside-code
       "\\(?:^\\|[[:space:](]\\)\\(\\+[^+[:space:]]\\(?:[^+|\n]*[^+[:space:]]\\)?\\+\\)\\(?:$\\|[[:space:][:punct:]]\\)")
     1 'underline prepend))
  "Font-lock keywords for `my-textile-mode'.")

(define-derived-mode my-textile-mode text-mode "Textile"
  "Minimal major mode for Redmine Textile markup."
  (setq-local font-lock-defaults '(my-textile-font-lock-keywords t))
  (setq-local font-lock-multiline t)
  (add-hook 'font-lock-extend-region-functions #'my-textile--extend-region nil t)
  ;; Tables are only readable when rows are not wrapped.
  (setq-local truncate-lines t)
  (visual-line-mode -1)
  ;; C-c @ / outline-minor-mode can fold by headings.
  (setq-local outline-regexp "h[1-6]")
  (setq-local outline-level (lambda () (- (char-after (1+ (point))) ?0))))

;;; Preview: pandoc textile -> HTML, rendered by the built-in shr.

(defcustom my-textile-pandoc "pandoc"
  "Pandoc executable used by `my-textile-preview'."
  :type 'string
  :group 'my-textile)

(defvar-local my-textile--preview-buffer nil "Preview buffer of this source.")
(defvar-local my-textile--source-buffer nil "Source buffer of this preview.")

(defun my-textile--redmine-to-textile (text)
  "Drop Redmine-only macros that pandoc does not understand."
  (with-temp-buffer
    (insert text)
    (goto-char (point-min))
    ;; {{toc}} / {{>toc}} lines and the }} closing a {{collapse}}.
    (while (re-search-forward "^[ \t]*\\(?:{{[<>]?toc}}\\|}}\\)[ \t]*\n?" nil t)
      (replace-match ""))
    (goto-char (point-min))
    ;; {{collapse(Title)  ->  *Title*
    (while (re-search-forward "^[ \t]*{{collapse\\(?:(\\([^)\n]*\\))\\)?[ \t]*$" nil t)
      (replace-match (if (match-beginning 1) "*\\1*\n" "") t))
    ;; Redmine's <pre><code class="lang"> is shown literally by pandoc.
    (goto-char (point-min))
    (while (re-search-forward "<pre>[ \t]*<code\\b[^>]*>\\|</code>[ \t]*</pre>" nil t)
      (replace-match (if (string-prefix-p "<pre" (match-string 0)) "<pre>" "</pre>") t t))
    (buffer-string)))

(defun my-textile--flatten-tables (dom)
  "Move rows out of thead/tbody: shr draws those as a table in a table."
  (dolist (table (dom-by-tag dom 'table))
    (setcdr (cdr table)
            (cl-loop for c in (dom-children table)
                     append (if (and (consp c) (memq (dom-tag c) '(thead tbody tfoot)))
                                (dom-non-text-children c)
                              (list c)))))
  dom)

(define-derived-mode my-textile-preview-mode special-mode "Textile-Preview"
  "Rendered Textile preview.  \\`g' re-renders."
  (setq-local revert-buffer-function
              (lambda (&rest _)
                (if (buffer-live-p my-textile--source-buffer)
                    (with-current-buffer my-textile--source-buffer
                      (my-textile--render-preview))
                  (user-error "Source buffer is gone")))))

(defun my-textile--render-preview ()
  "Render the current Textile buffer into its preview buffer."
  (let* ((exe (or (executable-find my-textile-pandoc)
                  (user-error "pandoc not found: install it (brew install pandoc / apt install pandoc)")))
         (text (my-textile--redmine-to-textile
                (buffer-substring-no-properties (point-min) (point-max))))
         (src (current-buffer))
         (out (or (and (buffer-live-p my-textile--preview-buffer) my-textile--preview-buffer)
                  (setq my-textile--preview-buffer
                        (get-buffer-create (format "*Textile preview: %s*" (buffer-name))))))
         dom)
    (with-temp-buffer
      (insert text)
      (let ((coding-system-for-read 'utf-8) (coding-system-for-write 'utf-8))
        (unless (eq 0 (call-process-region (point-min) (point-max) exe t t nil
                                           "-f" "textile" "-t" "html"))
          (user-error "pandoc failed: %s" (string-trim (buffer-string)))))
      (setq dom (my-textile--flatten-tables
                 (libxml-parse-html-region (point-min) (point-max)))))
    (with-current-buffer out
      (unless (derived-mode-p 'my-textile-preview-mode)
        (my-textile-preview-mode))
      (setq my-textile--source-buffer src)
      (let ((inhibit-read-only t)
            (pos (point))
            (starts (mapcar (lambda (w) (cons w (window-start w)))
                            (get-buffer-window-list out nil t)))
            (shr-use-fonts nil)
            (shr-table-horizontal-line ?─)
            (shr-table-vertical-line ?│)
            (shr-table-corner ?┼))
        (erase-buffer)
        (shr-insert-document dom)
        (goto-char (min pos (point-max)))
        (dolist (ws starts)
          (set-window-start (car ws) (min (cdr ws) (point-max)) t))))
    out))

(defun my-textile--refresh-preview ()
  "Re-render the preview on save, if it is open."
  (when (buffer-live-p my-textile--preview-buffer)
    (my-textile--render-preview)))

(defun my-textile-preview ()
  "Toggle between the Textile source and its rendered preview.
The preview replaces the source in the same window and refreshes on save."
  (interactive)
  (if (derived-mode-p 'my-textile-preview-mode)
      (if (buffer-live-p my-textile--source-buffer)
          (switch-to-buffer my-textile--source-buffer)
        (user-error "Source buffer is gone"))
    (add-hook 'after-save-hook #'my-textile--refresh-preview nil t)
    (switch-to-buffer (my-textile--render-preview))))

(keymap-set my-textile-mode-map "C-c C-p" #'my-textile-preview)
(keymap-set my-textile-preview-mode-map "C-c C-p" #'my-textile-preview)
(add-to-list 'auto-mode-alist '("\\.textile\\'" . my-textile-mode))

(provide 'textile-config)
;;; textile-config.el ends here
