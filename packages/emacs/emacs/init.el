;;; init.el --- Emacs config entry point -*- lexical-binding: t -*-

;;; startup and error suppression
(setq gc-cons-threshold (* 10 1000 1000))
(setq byte-compile-warnings '(not obsolete))
(setq warning-suppress-log-types '((comp) (bytecomp)))
(setq native-comp-async-report-warnings-errors 'silent)

(add-to-list 'load-path (expand-file-name "modules" user-emacs-directory))
(require 'config-base)
(require 'config-packages)
(require 'config-maps)

;; Reset gc to default threshold
(setq gc-cons-threshold (* 2 1000 1000))
