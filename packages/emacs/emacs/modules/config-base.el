;;; config-base.el --- Base Emacs settings -*- lexical-binding: t -*-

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

;; No littering!
(setopt backup-directory-alist `(("." . "~/.local/share/emacs/backups")))
(setopt auto-save-list-file-prefix "~/.local/share/emacs/auto-save-list/.saves-")
;; #file# auto-saves and .#file lock files (the trailing t uniquifies by full path)
(make-directory "~/.local/share/emacs/auto-saves/" t)
(make-directory "~/.local/share/emacs/locks/" t)
(setopt auto-save-file-name-transforms `((".*" "~/.local/share/emacs/auto-saves/" t)))
(setopt lock-file-name-transforms `((".*" "~/.local/share/emacs/locks/" t)))
(setopt recentf-save-file "~/.local/state/emacs/recentf.eld")
(setopt bookmark-default-file "~/.local/state/emacs/bookmarks")
(setopt bookmark-save-flag 1)           ; save on every change, not only on exit
(make-directory "~/.local/state/emacs/" t)
(setopt tramp-backup-directory-alist `(("." . "~/.local/share/emacs/backups/")))
;; .file.~undo-tree~ persistent undo history; without this it is written next to each file
(setq undo-tree-history-directory-alist `(("." . "~/.local/share/emacs/undo-tree/")))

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
(setopt display-time-format "%a %F %I:%M:%S %p")
(setopt display-time-interval 1)
(display-time-mode)

;; .pl is Prolog, not Perl
(add-to-list 'auto-mode-alist '("\\.pl\\'" . prolog-mode))

(provide 'config-base)
