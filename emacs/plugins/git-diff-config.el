;;; git-diff-config.el --- Local Git diff viewer and inline highlighting -*- lexical-binding: t; -*-
(require 'diff-mode)
(require 'subr-x)
(require 'vc-git)

;;; Repository-wide diff viewer

(defvar-local my-git-diff-staged-only nil
  "Whether this diff buffer shows only the Git index.")

(defun my-git-diff--git (allow-differences &rest args)
  "Run Git with ARGS and return its output.
When ALLOW-DIFFERENCES is non-nil, accept exit status 1 with a patch."
  (with-temp-buffer
    ;; Literal non-ASCII paths let diff-mode open the corresponding files.
    (let ((status (apply #'process-file "git" nil '(t t) nil
                         "--no-pager" "-c" "core.quotePath=false" args)))
      (goto-char (point-min))
      (unless (or (eq status 0)
                  (and allow-differences (eq status 1) (looking-at-p "diff --git ")))
        (user-error "Git %s failed: %s" (car args) (string-trim (buffer-string))))
      (buffer-string))))

(defun my-git-diff--patch (&rest args)
  "Return a Git patch using ARGS."
  (apply #'my-git-diff--git (equal (car args) "--no-index") "diff"
         "--no-color" "--no-ext-diff" "--no-textconv"
         "--src-prefix=a/" "--dst-prefix=b/" args))

(defun my-git-diff--base ()
  "Return HEAD, or the empty tree before the first commit."
  (if (eq (process-file "git" nil nil nil "rev-parse" "--verify" "--quiet" "HEAD") 0)
      "HEAD"
    (string-trim (my-git-diff--git nil "hash-object" "-t" "tree" null-device))))

(defun my-git-diff--untracked-patch ()
  "Return patches for untracked, non-ignored files without staging them."
  (mapconcat
   (lambda (path)
     (if (or (file-symlink-p path) (file-regular-p path))
         ;; In a no-index diff, a bare "-" can mean standard input.
         (my-git-diff--patch "--no-index" "--" null-device
                             (if (equal path "-") "./-" path))
       ""))
   (split-string (my-git-diff--git nil "ls-files" "--others" "--exclude-standard" "-z")
                 "\0" t)
   ""))

(defun my-git-diff-refresh (&rest _)
  "Refresh the current Git diff buffer from disk."
  (let ((output (if my-git-diff-staged-only
                    (my-git-diff--patch "--cached" "--")
                  (concat (my-git-diff--patch (my-git-diff--base) "--")
                          (my-git-diff--untracked-patch)))))
    (let ((inhibit-read-only t)
          (position (point)))
      (erase-buffer)
      (insert (if (string-empty-p output) "No changes.\n" output))
      (goto-char (min position (point-max)))
      (set-buffer-modified-p nil))))

(defconst my-git-diff--remote-script
  "set -eu
patch() { git --no-pager -c core.quotePath=false diff --no-color --no-ext-diff --no-textconv --src-prefix=a/ --dst-prefix=b/ \"$@\"; }
if [ \"$1\" = staged ]; then patch --cached --; exit; fi
base=$(git rev-parse --verify --quiet HEAD || git hash-object -t tree /dev/null)
patch \"$base\" --
git ls-files --others --exclude-standard -z | while IFS= read -r -d '' path; do
  if [[ -f $path || -L $path ]]; then
    patch --no-index -- /dev/null \"./$path\" || [[ $? = 1 ]]
  fi
done"
  "Run on the remote host, including all per-file operations.")

(defun my-git-diff-remote-refresh (&rest _)
  "Fetch the patch asynchronously from the remote working directory."
  (when (get-buffer-process (current-buffer))
    (user-error "Diff is already running"))
  (let ((inhibit-read-only t)) (erase-buffer))
  (setq mode-line-process ": fetching")
  (force-mode-line-update)
  (make-process
   :name "remote-git-diff" :buffer (current-buffer) :file-handler t
   :connection-type 'pipe :noquery t
   :command (list "bash" "-o" "pipefail" "-c" my-git-diff--remote-script
                  "git-diff" (if my-git-diff-staged-only "staged" "all"))
   :filter (lambda (process text)
             (when (buffer-live-p (process-buffer process))
               (with-current-buffer (process-buffer process)
                 (let ((inhibit-read-only t))
                   (save-excursion (goto-char (point-max)) (insert text))))))
   :sentinel (lambda (process event)
               (when (and (memq (process-status process) '(exit signal))
                          (buffer-live-p (process-buffer process)))
                 (with-current-buffer (process-buffer process)
                   (let ((inhibit-read-only t))
                     (if (zerop (process-exit-status process))
                         (when (= (buffer-size) 0) (insert "No changes.\n"))
                       (goto-char (point-max)) (insert "\nGit diff: " event))
                     (setq mode-line-process nil)
                     (set-buffer-modified-p nil)
                     (force-mode-line-update))))))
  nil)

(defun my-git-diff-visit (prefix)
  "Visit a patch file as data when it occurs inside a repository diff."
  (interactive "P")
  (let ((location
         (unless prefix
           (save-excursion
             (beginning-of-line)
             (let ((end (point)) (case-fold-search nil))
               (when (re-search-backward "^diff --git " nil t)
                 (when (re-search-forward "^\\+\\+\\+ b/\\([^\n]+\\.\\(?:patch\\|diff\\)\\)\t?$" end t)
                   (let ((path (match-string-no-properties 1)) (line 1))
                     (goto-char end)
                     (when (re-search-backward "^@@ -[0-9,]+ +\\+\\([0-9]+\\)" (save-excursion (re-search-backward "^diff --git ") (point)) t)
                       (setq line (string-to-number (match-string 1)))
                       (forward-line 1)
                       (while (< (point) end)
                         (when (memq (char-after) '(?+ ?\s)) (setq line (1+ line)))
                         (forward-line 1)))
                     (cons path line)))))))))
    (if (not location) (diff-goto-source prefix)
      (find-file (expand-file-name (car location) default-directory))
      (goto-char (point-min))
      (forward-line (max 0 (1- (cdr location)))))))

(defun my-git-diff (staged-only)
  "Show saved changes against HEAD, including new untracked files.
With a prefix argument STAGED-ONLY, show only staged changes.
Ignored files and unsaved edits are not included."
  (interactive "P")
  (unless (or (file-remote-p default-directory) (executable-find "git"))
    (user-error "Git is not on PATH"))
  (let* ((root (or (vc-git-root default-directory)
                   (user-error "Not in a Git repository")))
         (buffer (get-buffer-create
                  (format "*Git diff%s: %s*" (if staged-only " (staged)" "")
                          (abbreviate-file-name root)))))
    (with-current-buffer buffer
      (setq default-directory root)
      (unless (derived-mode-p 'diff-mode)
        (diff-mode))
      (use-local-map (copy-keymap (current-local-map)))
      (local-set-key (kbd "RET") #'my-git-diff-visit)
      (setq-local my-git-diff-staged-only staged-only
                  revert-buffer-function (if (file-remote-p root)
                                             #'my-git-diff-remote-refresh
                                           #'my-git-diff-refresh))
      (read-only-mode 1)
      (funcall revert-buffer-function))
    (pop-to-buffer buffer)))

(global-set-key (kbd "C-c d") #'my-git-diff)

;;; Inline changes in visited Git files

(defface my-git-diff-added-line
  '((((background dark)) :background "#163021" :extend t)
    (t :background "#dafbe1" :extend t))
  "Background for an added line in a Git file.")

(defface my-git-diff-changed-line
  '((((background dark)) :background "#182c43" :extend t)
    (t :background "#ddf4ff" :extend t))
  "Background for a modified line in a Git file.")

(defface my-git-diff-deletion-marker
  '((t :inherit error :weight bold))
  "Face for the inline marker where Git lines were deleted.")

(defun my-git-diff-highlight-line (overlay type _shape)
  "Use diff-hl's OVERLAY to display a change of TYPE in the text area."
  (pcase type
    ('delete
     (overlay-put overlay 'before-string
                  (propertize "− " 'face 'my-git-diff-deletion-marker)))
    ((or 'insert 'change)
     (move-overlay overlay (point) (line-beginning-position 2))
     (overlay-put overlay 'face (if (eq type 'insert)
                                    'my-git-diff-added-line
                                  'my-git-diff-changed-line)))))

(defun my-git-diff-enable-highlight ()
  "Enable inline highlighting in a Git-tracked file."
  (when (and buffer-file-name
             (not (derived-mode-p 'image-mode))
             (eq (vc-backend buffer-file-name) 'Git))
    (diff-hl-mode 1)))

;; Packages are installed explicitly by scripts/install-packages.py.
(when (require 'diff-hl-flydiff nil t)
  (setq diff-hl-highlight-function #'my-git-diff-highlight-line)
  (keymap-set diff-hl-mode-map "M-p" #'diff-hl-previous-hunk)
  (keymap-set diff-hl-mode-map "M-n" #'diff-hl-next-hunk)
  (diff-hl-flydiff-mode 1)
  (add-hook 'find-file-hook #'my-git-diff-enable-highlight 90))

(provide 'git-diff-config)
;;; git-diff-config.el ends here
