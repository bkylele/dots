;;; config-maps.el --- Keymaps -*- lexical-binding: t -*-

(keymap-set minibuffer-local-map "C-w" #'backward-kill-word)

(define-key evil-motion-state-map (kbd "K") 'nil)

(define-key evil-normal-state-map (kbd "u") 'evil-undo)
(define-key evil-normal-state-map (kbd "U") 'evil-redo)

(evil-set-leader nil (kbd "SPC"))

(evil-define-key 'normal 'global (kbd "<leader>s") (lambda () (interactive) (evil-ex "%s/")))
(evil-define-key 'visual 'global (kbd "<leader>s") (lambda () (interactive) (evil-ex "s/")))

(evil-define-key 'normal 'global (kbd "<leader>f") 'avy-goto-char-timer)
(evil-define-key 'normal 'global (kbd "<leader>d") 'avy-kill-whole-line)
(evil-define-key 'normal 'global (kbd "<leader>y") 'avy-kill-ring-save-whole-line)

(evil-define-key 'normal 'global (kbd "<leader>b") 'consult-buffer)
(evil-define-key 'normal 'global (kbd "<leader>pv") 'dired-jump)
(evil-define-key 'normal 'global (kbd "<leader>ps") 'consult-ripgrep)
(evil-define-key 'normal 'global (kbd "<leader>pf") 'consult-find)
(evil-define-key 'normal 'global (kbd "<leader>p^") 'dashboard-open)

(evil-define-key 'normal 'global (kbd "<leader>a") 'embark-act)
(evil-define-key 'normal 'global (kbd "<leader>t") 'tab-bar-transient)
(evil-define-key 'normal 'global (kbd "<leader>g") 'magit-status)
(evil-define-key 'normal 'global (kbd "<leader>SPC") 'execute-extended-command)

(evil-define-key 'normal 'global (kbd "<leader>u") 'undo-tree-visualize)

(provide 'config-maps)
