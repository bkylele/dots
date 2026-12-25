;;; config-packages.el --- Packages -*- lexical-binding: t -*-

;;;
;;; Evil mode and editor
;;;

(use-package evil
  :init
  (setq evil-want-keybinding nil)
  (setq evil-want-C-u-scroll t)
  (setq evil-undo-system 'undo-tree)
  (setq-default evil-symbol-word-search t)
  :config
  (evil-mode)
  (defalias 'forward-evil-word 'forward-evil-symbol))

(use-package evil-collection
  :init
  (setq evil-collection-key-blacklist '("SPC"))
  :config
  (evil-collection-init))

(use-package evil-surround
  :config
  (global-evil-surround-mode))

(use-package evil-commentary
  :config
  (evil-commentary-mode))

(use-package undo-tree
  :config
  (global-undo-tree-mode))

(use-package avy
  :config
  (setq avy-timeout-seconds 0.3))

;;;
;;; Projects and IDE features
;;;

(use-package magit)
(use-package consult)
(use-package embark-consult)
(use-package embark
  :demand t
  :after (avy embark-consult)
  :init
  ;; Add the option to run embark when using avy
  (defun bedrock/avy-action-embark (pt)
    (unwind-protect
        (save-excursion
          (goto-char pt)
          (embark-act))
      (select-window
       (cdr (ring-ref avy-ring 0))))
    t)

  ;; After invoking avy-goto-char-timer, hit "." to run embark at the next
  ;; candidate you select
  (setf (alist-get ?. avy-dispatch-alist) 'bedrock/avy-action-embark))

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

(use-package doom-modeline
  :config
  (doom-modeline-mode))

(use-package dashboard
  :init
  (setq initial-buffer-choice 'dashboard-open)
  (setq dashboard-startup-banner 'logo)
  (setq dashboard-center-context t)
  (setq dashboard-vertically-center-content t)
  :config
  (dashboard-setup-startup-hook))

;;;
;;; Misc
;;;

(use-package nix-mode)

(use-package which-key
  :config
  (which-key-mode)
  (setq which-key-idle-delay 0.2))

(use-package marginalia
  :bind (:map minibuffer-local-map
              ("M-A" . marginalia-cycle))
  :config
  (marginalia-mode))

(use-package vertico
  :config
  (vertico-mode))

(use-package transient
  :config
  (transient-define-prefix tab-bar-transient ()
    "tab-bar menu"
    [["creation"
      ("t" "new tab" tab-bar-new-tab)
      ("n" "next command in new tab" other-tab-prefix)]
     ["movement"
      ("j" "jump to tab" tab-switch)
      ("h" "move left" tab-previous :transient t)
      ("l" "move right" tab-next :transient t)]]
    [["management"
      ;; ("r" "rename tab" tab-rename)
      ("d" "rename tab" tab-close)
      ("u" "rename tab" tab-undo)]]
    [[""
      ("q" "done" transient-quit-one)]]))

;; (use-package vte
;;   :ensure t)

; (use-package org
;   :config
;   (setq org-agenda-files '("~/dox/org/")))

; (use-package org-bullets
;   :ensure t)

; (add-hook 'org-mode-hook (lambda () (org-bullets-mode 1)))

(provide 'config-packages)
