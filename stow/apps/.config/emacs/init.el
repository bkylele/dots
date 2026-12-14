;; Make gc pauses faster by decreasing the threshold.  -*- lexical-binding: t; -*-
(setq gc-cons-threshold (* 50 1000 1000))

;;; ==================================
;;;             General
;;; ==================================

(setq inhibit-startup-message t)
(setq visible-bell nil)

(menu-bar-mode -1)
(tool-bar-mode -1)
(scroll-bar-mode -1)
(setq default-frame-alist '((undecorated . t)))

(column-number-mode)
(setq display-line-numbers-type 'relative)
(global-display-line-numbers-mode 't)

(load-theme 'modus-operandi-tinted)

;;; ==================================
;;;             Packages
;;; ==================================

(require 'package)
(add-to-list 'package-archives
	     '("melpa" . "https://melpa.org/packages/"))

(package-initialize)
(package-refresh-contents)

(unless (package-installed-p 'use-package)
   (package-refresh-contents)
   (package-install 'use-package))

;;;
;;; Evil mode and editor
;;;

(use-package evil
  :ensure t
  :init
  (setq evil-want-keybinding nil)
  (setq evil-want-C-u-scroll t)
  (setq evil-undo-system 'undo-tree)
  :config
  (evil-mode)

  (define-key evil-motion-state-map (kbd "K") 'nil)

  (define-key evil-normal-state-map (kbd "u") 'evil-undo)
  (define-key evil-normal-state-map (kbd "U") 'evil-redo)

  (evil-define-key 'normal 'global (kbd "vv") 'evil-visual-line)

  (evil-set-leader nil (kbd "SPC"))
  (evil-define-key 'normal 'global (kbd "<leader>SPC") 'execute-extended-command)
  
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
  :ensure t
  :config
  (evil-collection-init))

(use-package evil-escape
  :ensure t
  :config
  (evil-escape-mode)
  (setq-default evil-escape-key-sequence "jk"))

(use-package evil-surround
  :ensure t
  :config
  (global-evil-surround-mode))

(use-package evil-commentary
  :ensure t
  :config
  (evil-commentary-mode))

(use-package undo-tree
  :ensure t
  :init
  (setq undo-tree-history-directory-alist
        `(("." . ,(expand-file-name "undo-tree-history" user-emacs-directory))))
  :config
  (global-undo-tree-mode)
  (evil-define-key 'normal 'global (kbd "<leader>u") 'undo-tree-visualize))

(use-package avy
  :ensure t
  :config
  ;; (evil-define-key 'normal 'global (kbd "f") 'avy-goto-word-1)
  ;; (evil-define-key 'normal 'global (kbd "f") 'avy-goto-char)
  (setq avy-timeout-seconds 0.3)
  (evil-define-key 'normal 'global (kbd "f") 'avy-goto-char-timer)
  (evil-define-key 'normal 'global (kbd "<leader>f") 'avy-goto-line))

;;;
;;; Projects and IDE features
;;;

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
   '(avy company dashboard doom-modeline eldoc-box evil-collection
	 evil-commentary evil-escape evil-surround helm-projectile
	 org-bullets undo-fu undo-fu-session undo-tree vterm))
 '(warning-suppress-log-types '((files missing-lexbind-cookie "~/.config/emacs/init.el"))))
(custom-set-faces
 ;; custom-set-faces was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 )
