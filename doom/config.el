;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;; Place your private configuration here! Remember, you do not need to run 'doom
;; sync' after modifying this file!


;; Some functionality uses this to identify you, e.g. GPG configuration, email
;; clients, file templates and snippets. It is optional.
;; (setq user-full-name "John Doe"
;;       user-mail-address "john@doe.com")
(setq user-full-name "Binjian Xin"
      user-mail-address "binjian.xin@gmail.com")

;; Doom exposes five (optional) variables for controlling fonts in Doom:
;;
;; - `doom-font' -- the primary font to use
;; - `doom-variable-pitch-font' -- a non-monospace font (where applicable)
;; - `doom-big-font' -- used for `doom-big-font-mode'; use this for
;;   presentations or streaming.
;; - `doom-symbol-font' -- for symbols
;; - `doom-serif-font' -- for the `fixed-pitch-serif' face
;;
;; See 'C-h v doom-font' for documentation and more examples of what they
;; accept. For example:
;;
;;(setq doom-font (font-spec :family "Fira Code" :size 12 :weight 'semi-light)
;;      doom-variable-pitch-font (font-spec :family "Fira Sans" :size 13))
;;
;; If you or Emacs can't find your font, use 'M-x describe-font' to look them
;; up, `M-x eval-region' to execute elisp code, and 'M-x doom/reload-font' to
;; refresh your font settings. If Emacs still can't find your font, it likely
;; wasn't installed correctly. Font issues are rarely Doom issues!

(setq doom-font (font-spec :family "Iosevka NF" :size 14 :weight 'medium)
      doom-serif-font doom-font
      doom-symbol-font (font-spec :family "Iosevka NF")
      doom-variable-pitch-font (font-spec :family "Iosevka NF" :size 14 :weight 'extra-bold))

(setq use-default-font-for-symbols nil) 

(defun my-cjk-font()
  ;; Kanbun is a Unicode block, not a script name in current Emacs.
  (dolist (charset '(kana han cjk-misc hangul (#x3190 . #x319f) symbol bopomofo))
    (set-fontset-font t charset (font-spec :family "LXGW Wenkai Mono")))
  (dolist (charset '((#x2018 . #x2019)      ;; Curly single quotes "‘’"
                     (#x201c . #x201d)))))  ;; Curly double quotes "“”"


(add-hook! 'after-setting-font-hook
           #'my-cjk-font
           (set-fontset-font t 'latin (font-spec :family "Iosevka NF"))
           (set-fontset-font t 'symbol (font-spec :family "Iosevka NF"))
           (set-fontset-font t 'mathematical (font-spec :family "Iosevka NF"))
           (set-fontset-font t 'emoji (font-spec :family "Iosevka NF")))

;; There are two ways to load a theme. Both assume the theme is installed and
;; available. You can either set `doom-theme' or manually load a theme with the
;; `load-theme' function. This is the default:
;;(setq doom-theme 'leuven-dark)
(setq doom-theme 'catppuccin)

(defhydra doom-window-resize-hydra (:hint nil)
  "
             _k_ increase height
_h_ decrease width    _l_ increase width
             _j_ decrease height
"
  ("h" evil-window-decrease-width)
  ("j" evil-window-increase-height)
  ("k" evil-window-decrease-height)
  ("l" evil-window-increase-width)

  ("q" nil))

(map! :leader
      (:prefix "w"
       :desc "Hydra resize" "SPC" #'doom-window-resize-hydra/body))

;; This determines the style of line numbers in effect. If set to `nil', line
;; numbers are disabled. For relative line numbers, set this to `relative'.
(setq display-line-numbers-type t)


(setq persp-emacsclient-init-frame-behaviour-override "main")

;; Command to list ignored files:
;; $ git ls-files --others --ignored --exclude-standard --directory
(defun magit-ignored-files ()
  (magit-git-items "ls-files" "--others" "--ignored" "--exclude-standard" "-z" "--directory"))

(defun magit-insert-ignored-files ()
  (-when-let (files (magit-ignored-files))
    (magit-insert-section (ignored)
      (magit-insert-heading "Ignored files:")
      (magit-insert-un/tracked-files-1 files nil)
      (insert ?\n))))

(setq magit-status-headers-hook '(magit-insert-error-header
                                  magit-insert-diff-filter-header
                                  magit-insert-head-branch-header
                                  magit-insert-upstream-branch-header
                                  magit-insert-push-branch-header
                                  magit-insert-tags-header
                                  magit-insert-ignored-files
                                  ))

;; Keep status-buffer commit logs expanded, including newly fetched commits.
(after! magit
  (setf (alist-get 'unpushed magit-section-initial-visibility-alist) 'show
        (alist-get 'unpulled magit-section-initial-visibility-alist) 'show)

  ;; Magit normally restores the previous fold state before consulting the
  ;; initial-visibility alist.  Override that restored state for commit logs.
  (defun my-magit-show-commit-log-sections (section)
    (when (memq (oref section type) '(recent unpulled unpushed))
      'show))

  (add-hook 'magit-section-set-visibility-hook
            #'my-magit-show-commit-log-sections -90))

(defun magit-add-current-buffer ()
  "Adds (with force) the file from the current buffer to the git repo"
  (interactive)
  (shell-command (concat "git add -f "
                         (shell-quote-argument buffer-file-name))))


(setq dired-dwim-target t)

(with-eval-after-load 'info
  (info-initialize) ; Consult INFOPATH.
  ;; Always add the default value, regardless of what INFOPATH says.
  (dolist (info-dir (Info-default-dirs))
    (add-to-list 'Info-directory-list info-dir)))


;; Use MIT Scheme for Org Babel blocks that omit :scheme.
(setq geiser-default-implementation 'mit)

(after! geiser-mit
  ;; MIT Scheme 12.1 fails to compile Geiser's support code via load.scm.
  (defun my-geiser-mit-args ()
    "Load Geiser's Scheme support directly from source."
    (list "--load" (expand-file-name "geiser/emacs.scm" geiser-mit-scheme-dir)))
  (advice-add 'geiser-mit--parameters :override #'my-geiser-mit-args))

(defun my-sicp-run-region (beg end)
  "Run the selected SICP example in a fresh MIT Scheme process."
  (interactive "r")
  (shell-command-on-region beg end "mit-scheme --quiet"))

(with-eval-after-load 'info
  ;; Info reuses the same buffer when switching manuals.
  (keymap-set Info-mode-map "M-|"
              '(menu-item "" my-sicp-run-region
                :filter (lambda (command)
                          (and (or (evil-visual-state-p) (use-region-p))
                               (stringp Info-current-file)
                               (equal (file-name-base Info-current-file) "sicp")
                               command)))))

;; If you use `org' and don't want your org files in the default location below,
;; change `org-directory'. It must be set before org loads!
(setq org-directory  (concat (getenv "HOME") "/.org.d"))

;; set export path
(setq org-publish-project-alist
      '(("org-notes"
         :base-directory (concat (getenv "HOME") "/.org.d")
         :publishing-function org-html-publish-to-html
         :publishing-directory (concat (getenv "HOME") "/.org.d/exports")
         )

        ("org-static"
         :base-extension "png"
         :base-directory (concat (getenv "HOME") "/.org.d")
         :publishing-function org-publish-attachment
         :publishing-directory (concat (getenv "HOME") "/.org.d/exports")
         )

        ("org" :components ("org-notes" "org-static"))))


(after! org
  (load-library "ox-reveal")
  (setq org-todo-keywords
        '((sequence "TODO(t)" "STARTED(s!)" "|" "DONE(d!)" "WAITING(w@/!)" "DELEGATED(g@/!)" "CANCELLED(c@)" "DEFERRED(f@)"))))

(setq org-agenda-files (list (concat (getenv "HOME") "/.org.d/agenda/projects.org")
                             (concat (getenv "HOME") "/.org.d/agenda/managements.org")
                             (concat (getenv "HOME") "/.org.d/agenda/research.org")))


(setq org-tag-alist '(("battery" . ?b) ("veos" . ?v) ("simulation" . ?s) ("research" . ?r)))

;; set org-roam directory
(setq org-roam-directory (concat (getenv "HOME") "/.org.d/roam"))


(setq org-element-use-cache nil)

;;(setq yas-snippet-dirs '(
;;	         (concat (getenv "HOME") "/.org.d/snippets/doom-suite")
;;                         (concat (getenv "HOME") "/.org.d/snippets/andreacrotti-suite/snippets")
;;                         (concat (getenv "HOME") "/.org.d/snippets/mooerslab-org")
;;                         (concat (getenv "HOME") "/.org.d/snippets/madsdk-latex") ))
(yas-global-mode 1)


(latex-preview-pane-enable)
;;(setq lsp-tex-server 'digestif)
;; set XeTeX mode in TeX/LaTeX
(add-hook 'LaTeX-mode-hook
          (lambda()
            (add-to-list 'TeX-command-list '("XeLaTeX" "%`xelatex%(mode)%' %t" TeX-run-TeX nil t))
            (setq TeX-command-default "XeLaTeX")
            (setq TeX-save-query nil)
            (setq TeX-show-compilation t)))

                                        ;(setq browse-url-browser-function 'browse-url-default-windows-browser)
;;(add-hook LaTeX-mode-hook 'xenops-mode)

(use-package! websocket
  :after org-roam2)

(use-package! org-roam-ui
  :after org-roam2
  ;;  :hook (after-init . org-roam-ui-mode)
  :config
  (setq org-roam-ui-sync-theme t
        org-roam-ui-follow t
        org-roam-ui-update-on-save t
        org-roam-completion-everywhere t
        org-roam-ui-open-on-start t))
(setq org-superstar-headline-bullets-list '("⁖" "◉" "○" "✸" "✿"))
(setq org-superstar-item-bullet-alist '((?- . "•") (?+ . "☞") (?* . "★")))

(add-to-list 'auto-mode-alist '("\\.epub\\'" . nov-mode))

(setq org-journal-dir (concat (getenv "HOME") "/.org.d/journal")
      org-journal-date-prefix "#+TITLE: "
      org-journal-time-prefix "* "
      org-journal-date-format "%a, %Y-%m-%d"
      org-journal-file-format "%Y-%m-%d.org")
(setq org-journal-enable-agenda-integration t)
(setq auto-save-default t
      make-backup-files t)

(setq confirm-kill-emacs nil)

;; Keep vterm's native-module build independent of a stale compiler inherited
;; by a long-running GUI Emacs (for example, after Homebrew upgrades GCC).
(setq vterm-module-cmake-args "-DCMAKE_C_COMPILER=/usr/bin/clang")

(let ((alternatives '("doom-emacs-bw-light.svg"
                      "doom-emacs-flugo-slant_out_purple-small.png"
                      "doom-emacs-flugo-slant_out_bw-small.png")))
  (setq fancy-splash-image
        (concat doom-user-dir "splash/"
                (nth (random (length alternatives)) alternatives))))

(after! org
  (setq org-special-ctrl-a/e t)
  (setq org-special-ctrl-k t))

(use-package! org-super-agenda
  :after org-agenda
  :config
  (setq org-super-agenda-groups '((:auto-dir-name t)))
  (org-super-agenda-mode))

(use-package! org-archive
  :after org--file-cache
  :config
  (setq org-archive-location "archive.org::datetree/"))

(after! org-clock
  (setq org-clock-persist t)
  (setq org-clock-sound (concat (getenv "HOME") "/.local/resources/long-ding.wav"))
  (org-clock-persistence-insinuate))

;;(after! org-pomodoro
;;  (setq org-pomodoro-long-break-sound (concat (getenv "HOME") "/.local/resource/long-ding.wav")))
;; Tomatinho Pomodoro Timer

(after! org-pomodoro
  (setq org-pomodoro-audio-player "/usr/bin/aplay")
  (setq org-pomodoro-ticking-sound-p nil)
  (setq org-pomodoro-finished-sound-p t)
  ;;(setq org-pomodoro-overtime-sound (concat (getenv "HOME") "/.local/resources/Free-electro-house-drum-loop.wav"))
  (setq org-pomodoro-overtime-sound (concat (getenv "HOME") "/.local/resources/bell.wav"))
  (setq org-pomodoro-short-break-sound (concat (getenv "HOME") "/.local/resources/bell.wav"))
  (setq org-pomodoro-long-break-sound  (concat (getenv "HOME") "/.local/resources/bell_mulitple.wav"))
  (setq org-pomodoro-finished-sound  (concat (getenv "HOME") "/.local/resources/long-ding.wav"))
  (setq org-pomodoro-ticking-sound (concat (getenv "HOME") "/.local/resources/tick.wav"))
                                        ;(setq org-pomodoro-ticking-sound "/home/betsy/emacs.d/sms-alert-1-daniel_simon.wav")
                                        ;  (setq org-pomodoro-ticking-sound "/home/betsy/emacs.d/elpa/org-pomodoro-20220318.1618/resources/tick.wav")
  (setq org-pomodoro-start-sound (concat (getenv "HOME") "/.local/resources/bell.wav"))
  (setq org-pomodoro-start-sound-p t)
  (setq org-pomodoro-keep-killed-pomodoro-time t)
  (setq org-pomodoro-manual-break t)
  (setq org-pomodoro-clock-break t)
  (setq org-pomodoro-ticking-frequency 1)
  (setq org-pomodoro-ticking-sound-states '(:pomodoro :overtime))
  (setq org-pomodoro-length 25
        org-pomodoro-short-break-length 5)
  )

(use-package! org-jira
  :after org)
(make-directory (concat (getenv "HOME") "/.org.d/agenda/jira") 'ignore-if-exists)
;;(setq jiralib-url "https://jira.newrizon.work/")



(use-package! ai-code
  :bind ("C-c a" . ai-code-menu)
  :config
  (ai-code-set-backend 'codex))

;; Show offline Chinese definitions when hovering over English words.
(load! "hover-zh")
(hover-zh-mode 1)

(use-package! gt
  :commands gt-translate
  :init
  (map! :v "C-c t" #'gt-translate)
  :config
  ;; GT overlays share the source buffer's wrapping settings.
  (defvar-local my-gt-wrap-state nil)
  (defvar-local my-gt-overlays nil)

  (defun my-gt-restore-wrapping ()
    (unless (seq-some #'overlay-buffer my-gt-overlays)
      (remove-hook 'post-command-hook #'my-gt-restore-wrapping t)
      (buffer-local-restore-state my-gt-wrap-state)
      (setq my-gt-wrap-state nil
            my-gt-overlays nil)))

  (defun my-gt-wrap-results (translator)
    (with-current-buffer (car (oref translator bounds))
      (save-restriction
        (widen)
        (setq my-gt-overlays (gt-overlay-render-get-overlays (point-min) (point-max))))
      (unless my-gt-wrap-state
        (setq my-gt-wrap-state
              (buffer-local-set-state truncate-lines nil
                                      truncate-partial-width-windows nil
                                      word-wrap t
                                      word-wrap-by-category t))
        (add-hook 'post-command-hook #'my-gt-restore-wrapping nil t))))

  (setq gt-langs '(en zh)
        gt-default-translator
        (gt-translator
         :engines (gt-bing-engine)
         :render (gt-overlay-render :then #'my-gt-wrap-results))))
