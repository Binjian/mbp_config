;;; hover-zh.el --- Offline English to Chinese mouse tooltips -*- lexical-binding: t; -*-

;; Data: https://github.com/skywind3000/ECDICT (see hover-zh/LICENSE).
(require 'sqlite)
(require 'tooltip)
(require 'subr-x)

(defgroup hover-zh nil "Translate English words under the mouse." :group 'convenience)
(defcustom hover-zh-delay 0.6
  "Seconds to wait after the mouse stops moving."
  :type 'number)

(defvar doom-data-dir)
(defvar hover-zh-database (expand-file-name "hover-zh/ecdict.sqlite" doom-data-dir))
(defvar hover-zh--db nil)
(defvar hover-zh--timer nil)
(defvar hover-zh--last nil)
(defvar hover-zh--since nil)
(defvar hover-zh--shown nil)

(defun hover-zh--lookup (word)
  "Look up WORD in the local dictionary."
  (unless hover-zh--db
    (setq hover-zh--db (sqlite-open hover-zh-database t)))
  (caar (sqlite-select hover-zh--db
                       "SELECT translation FROM dictionary WHERE word = ?"
                       (list (downcase word)))))

(defun hover-zh--word (pos)
  "Return the English word directly under POS, ignoring adjacent punctuation."
  (save-excursion
    (goto-char pos)
    (let ((case-fold-search nil))
      (when (looking-at-p "[A-Za-z]")
        (skip-chars-backward "A-Za-z")
        (let ((start (point)))
          (when (<= 2 (skip-chars-forward "A-Za-z") 60)
            (buffer-substring-no-properties start (point))))))))

(defun hover-zh--show (frame x y)
  "Translate text at pixel X, Y in FRAME, including nonselected windows."
  (when-let* ((posn (posn-at-x-y x y frame))
              (window (posn-window posn))
              ((window-live-p window))
              ((not (window-minibuffer-p window)))
              ((not (posn-area posn)))
              (pos (posn-point posn))
              ((integerp pos))
              (word (with-current-buffer (window-buffer window)
                      (hover-zh--word pos)))
              (entry (hover-zh--lookup word)))
    (let ((lines (seq-take (split-string entry "\n" t) 5)))
      (tooltip-show
       (concat word "\n"
               (mapconcat (lambda (line) (truncate-string-to-width line 66 nil nil "…"))
                          lines "\n")))
      (setq hover-zh--shown t))))

(defun hover-zh--dismiss ()
  "Dismiss our tooltip and wait for fresh mouse movement."
  (setq hover-zh--since nil)
  (when hover-zh--shown
    (setq hover-zh--shown nil)
    (when (display-graphic-p) (x-hide-tip))))

(defun hover-zh--poll ()
  "Sample mouse motion without intercepting mouse bindings or moving point."
  (let ((mouse (and (display-graphic-p) (frame-focus-state)
                    (not (active-minibuffer-window)) (mouse-pixel-position))))
    (cond
     ((not (equal mouse hover-zh--last))
      (hover-zh--dismiss)
      (setq hover-zh--last mouse)
      (when (and (eq (car mouse) (selected-frame))
                 (integerp (cadr mouse)) (integerp (cddr mouse)))
        (setq hover-zh--since (float-time))))
     ((and hover-zh--since (>= (- (float-time) hover-zh--since) hover-zh-delay))
      (setq hover-zh--since nil)
      (save-match-data
        (hover-zh--show (car mouse) (cadr mouse) (cddr mouse)))))))

;;;###autoload
(define-minor-mode hover-zh-mode
  "Show offline Chinese definitions when hovering over English text."
  :global t
  :group 'hover-zh
  (when hover-zh--timer (cancel-timer hover-zh--timer))
  (setq hover-zh--timer nil hover-zh--last nil)
  (hover-zh--dismiss)
  (cond
   ((not hover-zh-mode)
    (remove-hook 'pre-command-hook #'hover-zh--dismiss)
    (when hover-zh--db (sqlite-close hover-zh--db))
    (setq hover-zh--db nil))
   ((not (and (sqlite-available-p) (file-readable-p hover-zh-database)))
    (setq hover-zh-mode nil)
    (message "Hover translation requires SQLite and %s" hover-zh-database))
   (t
    (add-hook 'pre-command-hook #'hover-zh--dismiss)
    (setq hover-zh--timer (run-at-time 0.15 0.15 #'hover-zh--poll)))))

(provide 'hover-zh)
;;; hover-zh.el ends here
