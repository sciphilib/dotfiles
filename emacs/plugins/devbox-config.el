;;; devbox-config.el --- Remember a personal SSH project -*- lexical-binding: t; -*-

(defgroup devbox nil "Open a project over SSH." :group 'remote)
(defcustom devbox-project-directory nil
  "Last successfully opened SSH project.  Saved only in local custom.el."
  :type '(choice (const nil) directory) :group 'devbox)

(defun devbox--read-directory ()
  ;; Let OpenSSH resolve aliases, keys and ports from ~/.ssh/config.
  ;; HISTORY=t keeps these answers out of minibuffer history.
  (let ((host (read-string "SSH host or alias: " nil t))
        (user (read-string "SSH user (empty: SSH default): " nil t))
        (path (read-string "Project directory on host: " "~/" t)))
    (unless (string-match-p "\\`[[:alnum:]][[:alnum:]_.-]*\\'" host)
      (user-error "Enter a host name or SSH alias"))
    (unless (string-match-p "\\`[[:alnum:]_.-]*\\'" user)
      (user-error "Invalid SSH user"))
    (unless (or (string-prefix-p "/" path) (string-prefix-p "~/" path))
      (user-error "Use an absolute path or a path starting with ~/"))
    (format "/ssh:%s%s:%s" (if (equal user "") "" (concat user "@")) host path)))

(defun devbox-open (&optional configure)
  "Open the remembered project.  With prefix CONFIGURE, choose it again."
  (interactive "P")
  (let ((dir (if (or configure (not devbox-project-directory))
                 (devbox--read-directory)
               devbox-project-directory)))
    (unless (file-directory-p dir) (user-error "Remote directory unavailable"))
    (dired dir)
    (unless (equal dir devbox-project-directory)
      (customize-save-variable 'devbox-project-directory dir))))

(provide 'devbox-config)
;;; devbox-config.el ends here
