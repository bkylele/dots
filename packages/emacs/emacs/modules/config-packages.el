;;; config-packages.el --- Packages -*- lexical-binding: t -*-

(use-package emacs
  :config
  ;; Code folding config
  (setopt hs-show-indicators t)         ; Show collapse indicators in margin
  (setopt hs-display-lines-hidden t)    ; Show number of collapsed lines

  ;; Treesitter config
  ;; Enable tree-sitter in all available modes
  (setopt treesit-enabled-modes t)

  ;; Amount to highlight: integer between 1-4; 4 is max highlighting
  (setopt treesit-font-lock-level 3)

  ;; What to do if language grammar not installed: default is `ask';
  ;; other options are `always', and `ask-dir'.
  (setopt treesit-auto-install-grammar 'ask)

  ;; Install grammars to ~/.local/share/emacs/tree-sitter instead of the
  ;; read-only Nix store: the load path is where auto-install puts them, and
  ;; the history is the default `treesit-install-language-grammar' offers.
  (make-directory "~/.local/share/emacs/tree-sitter/" t)
  (setopt treesit-extra-load-path '("~/.local/share/emacs/tree-sitter"))
  (setq treesit--install-language-grammar-out-dir-history '("~/.local/share/emacs/tree-sitter"))

  :hook
  ;; Auto parenthesis matching
  ((prog-mode . electric-pair-mode)))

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

(use-package direnv
  :config
  (direnv-mode)
  ;; A tree-sitter mode asks to install a missing grammar while the file is
  ;; still being opened, before direnv has loaded that project's environment
  ;; (it updates after the command, for the buffer in the window). Load it
  ;; first, so the build finds the C compiler from the project's flake.
  (define-advice treesit-ensure-installed (:before (lang) direnv)
    (unless (or (treesit-language-available-p lang)
                (file-remote-p default-directory))
      (direnv-update-directory-environment default-directory))))

(use-package eglot
  ;; Configure hooks to automatically turn-on eglot for selected modes
  ; :hook
  ; (((python-mode ruby-mode elixir-mode) . eglot-ensure))

  :custom
  (eglot-send-changes-idle-time 0.1)
  (eglot-extend-to-xref t)              ; activate Eglot in referenced non-project files

  :config
  ;; Avoid changing line heights if your font is wonky. See
  ;; https://github.com/joaotavora/eglot/discussions/1492
  (setopt eglot-code-action-indicator "h")

  (fset #'jsonrpc--log-event #'ignore)  ; massive perf boost---don't log every event
  ;; Sometimes you need to tell Eglot where to find the language server
  (add-to-list 'eglot-server-programs
  ;              '(haskell-mode . ("haskell-language-server-wrapper" "--lsp")))
               '(c++-mode . ("clangd")))

  ;; You can set various options for each language server. For
  ;; example, you can raise the number of completions surfaced by a
  ;; given langauge server to Emacs:
  (setopt eglot-workspace-configuration
	  '((haskell (maxCompletions . 100))
	    (elixir  (maxCompletions . 100)))))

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

(use-package inhibit-mouse
  :custom
  ;; Disable highlighting of clickable text such as URLs and hyperlinks when
  ;; hovered by the mouse pointer.
  (inhibit-mouse-adjust-mouse-highlight t)

  ;; Disables the use of tooltips (show-help-function) during mouse events.
  (inhibit-mouse-adjust-show-help-function t)

  :init
  (if (daemonp)
      (add-hook 'server-after-make-frame-hook #'inhibit-mouse-mode)
    (inhibit-mouse-mode 1)))

(provide 'config-packages)
