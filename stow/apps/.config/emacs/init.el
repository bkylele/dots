;;; startup and error suppression
(setq gc-cons-threshold (* 10 1000 1000))
(setq byte-compile-warnings '(not obsolete))
(setq warning-suppress-log-types '((comp) (bytecomp)))
(setq native-comp-async-report-warnings-errors 'silent)

;;; ==================================
;;;             Built-in
;;; ==================================

(setq inhibit-startup-message t)
(setq visible-bell nil)

(menu-bar-mode -1)
(tool-bar-mode -1)
(scroll-bar-mode -1)
(setq default-frame-alist '((undecorated . t)))

(column-number-mode)
(global-display-line-numbers-mode 't)
(setopt mode-line-collapse-minor-modes t) ; nil default; set to `t' to hide minor modes

;; Setting *-resize-pixelwise to `t' lets frames/windows resize
;; smoothly at sub-character increments
(setq frame-resize-pixelwise t)
(pixel-scroll-precision-mode) ; Smooth scrolling

(load-theme 'modus-operandi-tinted)

(setopt indent-tabs-mode nil) ; Only use spaces to perform indentation
(setopt tab-width 4)

(setopt global-hl-line-sticky-flag 'window) ; Every window gets own hl-line instance
(global-hl-line-mode)

;; Show matching delimiters
(setopt show-paren-delay 0)
(setopt show-paren-mode t)
(setopt show-paren-style 'expression)   ; default is 'parenthesis and just does delimiters
(setopt show-paren-context-when-offscreen 'overlay)

;; Some systems don't do file notifications well; see
;; https://todo.sr.ht/~ashton314/emacs-bedrock/11
;; Set this to `nil' if Emacs is having trouble picking up changes.
(setopt auto-revert-avoid-polling t)
(setopt auto-revert-interval 5)
(setopt auto-revert-check-vc-info t)
(global-auto-revert-mode)

;;; === System ===

;; Save existing clipboard content to the kill ring---useful if you've
;; copied something from an external program and then kill some text
;; in Emacs shortly after. Also, deduplicate kill ring contents.
(setopt save-interprogram-paste-before-kill t)
(setopt kill-do-not-save-duplicates t)

;; Rebalance windows automatically when splitting
(setopt window-combination-resize t)

;; Don't ping url-looking things when running find-file
(setopt ffap-machine-p-known 'reject)

;; Prefer horizontal split on landscape monitors: `longest' is
;; default; can be `vertical' or `horizontal'.
;; See also the variable `split-width-threshold'.
(setopt split-window-preferred-direction 'longest)

;; Make all confirmation prompts use `y' or `n'.
(setopt use-short-answers t)

;; Make right-click do something sensible and shift-drag behave better.
;; probably not necessary since I don't use mouse but just incase.
(when (display-graphic-p)
  (mouse-shift-adjust-mode)
  (context-menu-mode))

;; Don't litter file system with *~ backup files
(defun bedrock--backup-file-name (fpath)
  "Return a new file path of a given file path.
If the new path's directories does not exist, create them."
  (let* ((backupRootDir (concat user-emacs-directory "emacs-backup/"))
	 (filePath (replace-regexp-in-string "[A-Za-z]:" "" fpath )) ; remove Windows driver letter in path
	 (backupFilePath (replace-regexp-in-string "//" "/" (concat backupRootDir filePath "~") )))
    (make-directory (file-name-directory backupFilePath) (file-name-directory backupFilePath))
    backupFilePath))
(setopt make-backup-file-name-function 'bedrock--backup-file-name)

;; Basic speedups
;;
;; Emacs works really hard to be incredibly compatible out-of-the-box
;; with a wide variety of languages. That comes at the cost of a
;; little performance. These tell Emacs to assume left-to-right text
;; in all buffers.
;; Remove/comment if you read right-to-left languages (Arabic, Hebrew, etc.)
(setq-default bidi-paragraph-direction 'left-to-right)
(setq bidi-inhibit-bpa t)

(setopt enable-recursive-minibuffers t)                ; Use the minibuffer whilst in the minibuffer
(setopt completion-cycle-threshold 1)                  ; TAB cycles candidates
(setopt completions-detailed t)                        ; Show annotations
(setopt tab-always-indent 'complete)                   ; When I hit TAB, try to complete, otherwise, indent
(setopt completion-styles '(basic initials substring)) ; Different styles to match input to candidates

(setopt minibuffer-visible-completions t)              ; Use ↑↓ to select candidates
(setopt completion-auto-help 'always)                  ; Open completion always; `lazy' another option
(setopt completions-max-height 20)                     ; This is an arbitrary value
(setopt completions-format 'one-column)                ; Makes it easier to scroll
(setopt completions-group t)
(completion-preview-mode)                              ; inline completion previews

;; Show the tab-bar as soon as tab-bar functions are invoked
(setopt tab-bar-show 1)

;; Add the time to the tab-bar, if visible
(add-to-list 'tab-bar-format 'tab-bar-format-align-right 'append)
(add-to-list 'tab-bar-format 'tab-bar-format-global 'append)
(setopt display-time-format "%a %F %T")
(setopt display-time-interval 1)
(display-time-mode)


;;; ==================================
;;;             Packages
;;; ==================================

(require 'package)
(add-to-list 'package-archives
	     '("melpa" . "https://melpa.org/packages/"))

;; (package-initialize)
;; (package-refresh-contents)
;; (unless (package-installed-p 'use-package)
;;    (package-refresh-contents)
;;    (package-install 'use-package))

(setq use-package-always-ensure t)

;;;
;;; Evil mode and editor
;;;

(use-package evil
  :init
  (setq evil-want-keybinding nil)
  (setq evil-want-C-u-scroll t)
  (setq evil-undo-system 'undo-tree)
  :config
  (evil-mode)

  (define-key evil-motion-state-map (kbd "K") 'nil)

  (define-key evil-normal-state-map (kbd "u") 'evil-undo)
  (define-key evil-normal-state-map (kbd "U") 'evil-redo)

  (evil-set-leader nil (kbd "SPC"))
  (evil-define-key 'normal 'global (kbd "<leader>SPC") 'execute-extended-command)
  (evil-define-key 'normal 'global (kbd "<leader>b") 'consult-buffer)
  (evil-define-key 'normal 'global (kbd "<leader>ps") 'consult-ripgrep)
  (evil-define-key 'normal 'global (kbd "<leader>pf") 'find-file)
  (evil-define-key 'normal 'global (kbd "C-w C-t") 'tab-bar-transient)
  (evil-define-key 'normal 'global (kbd "<leader>g") 'magit-status)
  
  ; (evil-define-key 'normal 'global (kbd "<leader>fed") (lambda () (interactive)
  ; 					 (find-file user-init-file)))

  ; (evil-define-key 'normal 'global (kbd "<leader>ff") 'helm-find-files)
  ; (evil-define-key 'normal 'global (kbd "<leader>pf") 'helm-projectile-find-file)
  ; (evil-define-key 'normal 'global (kbd "<leader>ps") 'helm-projectile-grep)
  ; (evil-define-key 'normal 'global (kbd "<leader>pp") 'helm-projectile-switch-project)
  
  ; (evil-define-key 'normal 'global (kbd "<leader>bb") 'helm-buffers-list)
  ; (evil-define-key 'normal 'global (kbd "<leader>bk") 'kill-current-buffer)

  ; (evil-define-key 'normal 'global (kbd "<leader>'") (lambda () (interactive)
  ; 				       (split-window-below 30)
  ; 				       (other-window 1)
  ; 				       (vterm)))
  )

(use-package evil-collection
  :config
  (evil-collection-init))

(use-package evil-escape
  :config
  (evil-escape-mode)
  (setq-default evil-escape-key-sequence "jk"))

(use-package evil-surround
  :config
  (global-evil-surround-mode))

(use-package evil-commentary
  :config
  (evil-commentary-mode))

(use-package undo-tree
  :init
  (setq undo-tree-history-directory-alist
        `(("." . ,(expand-file-name "undo-tree-history" user-emacs-directory))))
  :config
  (global-undo-tree-mode)
  (evil-define-key 'normal 'global (kbd "<leader>u") 'undo-tree-visualize))

(use-package avy
  :config
  ;; (evil-define-key 'normal 'global (kbd "f") 'avy-goto-word-1)
  (evil-define-key 'normal 'global (kbd "f") 'avy-goto-char)
  ;; (setq avy-timeout-seconds 0.3)
  ;; (evil-define-key 'normal 'global (kbd "f") 'avy-goto-char-timer)
  (evil-define-key 'normal 'global (kbd "<leader>f") 'avy-goto-line))

;;;
;;; Projects and IDE features
;;;

(use-package magit)
(use-package consult)

;; (use-package helm
;;   :ensure t
;;   :config
;;   (setq helm-M-x-fuzzy-match t)
;;   (helm-mode))

; (use-package helm-projectile
;   :ensure t
;   :config
;   (helm-projectile-on))

; (use-package projectile
;   :ensure t
;   :config
;   (projectile-mode))

; (use-package company
;   :ensure t
;   :config
;   (setq company-idle-delay 0.1)
;   (setq company-minimum-prefix-length 2))

; (use-package flymake
;   :ensure t
;   :config
;   (setq flymake-fringe-indicator-position 'right-fringe
;         flymake-suppress-zero-counters t
;         flymake-show-diagnostics-at-point 'except-flymake)
;   (set-face-attribute 'flymake-error nil :underline '(:color "red" :style wave))
;   (set-face-attribute 'flymake-warning nil :underline '(:color "yellow" :style wave))
;   (set-face-attribute 'flymake-note nil :underline '(:color "blue" :style wave)))

; (use-package eldoc-box
;   :ensure t)

; (use-package eglot
;   :hook
;   (
;    ;; (eglot-managed-mode . fly-make-mode)
;    (eglot-managed-mode . company-mode)
;    (eglot-managed-mode . eldoc-box-hover-mode)
;    )
;   :config
;   (add-to-list 'eglot-server-programs
; 	       '(java-mode . ("jdtls"))
; 	       '(rust-mode . ("rust-analyzer")))

	;  (setq eglot-autoshutdown t
	; eglot-send-changes-idle-time 0.2
	; eglot-ignored-server-capabilities '(:documentFormattingProvider)))

; ;; Add hooks for each programming language
; (add-hook 'java-mode-hook 'eglot-ensure)
; (add-hook 'rust-mode-hook 'eglot-ensure)


;;;
;;; Theme and appearance
;;;

; (load-theme 'gruvbox-dark-medium t)

; (use-package doom-modeline
;   :ensure t
;   :config
;   (doom-modeline-mode))

; (use-package dashboard
;   :ensure t
;   :config
;   (dashboard-setup-startup-hook)
;   (setq dashboard-startup-banner 'logo)
;   (setq dashboard-center-context t)
;   (setq dashboard-vertically-center-content t)
;   )


;;;
;;; Misc
;;;

;; (use-package vterm
;;   :ensure t)

(use-package which-key
  :config
  (which-key-mode)
  (setq which-key-idle-delay 0.2))

(use-package transient
  :config
  (transient-define-prefix tab-bar-transient ()
    "tab-bar menu"
    [["creation"
      ("t" "new tab" tab-bar-new-tab)
      ("n" "next command in new tab" other-tab-prefix)]
     ["movement"
      ("j" "jump to tab" tab-switch)
      ("h" "move left" tab-bar-move-tab-backward :transient t)
      ("l" "move right" tab-bar-move-tab :transient t)]]
    [["management"
      ;; ("r" "rename tab" tab-rename)
      ("d" "rename tab" tab-close)
      ("u" "rename tab" tab-undo)]]
    [[""
      ("q" "done" transient-quit-one)]]))

; (use-package org
;   :config
;   (setq org-agenda-files '("~/dox/org/")))

; (use-package org-bullets
;   :ensure t)

; (add-hook 'org-mode-hook (lambda () (org-bullets-mode 1)))

;; Reset gc to default threshold
(setq gc-cons-threshold (* 2 1000 1000))


(custom-set-variables
 ;; custom-set-variables was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 '(custom-safe-themes
   '("5a0ddbd75929d24f5ef34944d78789c6c3421aa943c15218bac791c199fc897d"
     "c46651ab216eb31e699be1bd5e6df8229b08005b534194c1ea92519b09661d71"
     default))
 '(helm-minibuffer-history-key "M-p")
 '(package-selected-packages
   '(avy company consult dashboard doom-modeline eldoc-box
         evil-collection evil-commentary evil-escape evil-surround
         helm-projectile magit org-bullets undo-fu undo-fu-session
         undo-tree vertico vterm))
 '(warning-suppress-log-types '((files missing-lexbind-cookie "~/.config/emacs/init.el"))))
(custom-set-faces
 ;; custom-set-faces was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 )
