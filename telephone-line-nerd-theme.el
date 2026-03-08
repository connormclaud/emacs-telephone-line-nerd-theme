;;; telephone-line-nerd-theme.el --- Nerd-icons-enhanced telephone-line theme -*- lexical-binding: t; -*-

;; Copyright (C) 2025 ConnorMcLaud

;; Author: ConnorMcLaud
;; URL: https://github.com/connormclaud/emacs-telephone-line-nerd-theme
;; Version: 0.3.0
;; Keywords: convenience mode-line
;; Package-Requires: ((emacs "27.1") (telephone-line "0.5") (nerd-icons "0.0.1"))

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;;; Commentary:

;; A telephone-line theme with nerd-icons for flycheck, git branch, and
;; major-mode icons.
;;
;; Usage:
;;   (require 'telephone-line-nerd-theme)
;;   (telephone-line-nerd-theme-setup)

;;; Code:

(require 'telephone-line)

(declare-function nerd-icons-codicon "nerd-icons" (icon-name &rest args))
(declare-function nerd-icons-devicon "nerd-icons" (icon-name &rest args))
(declare-function nerd-icons-icon-for-mode "nerd-icons" (mode &rest args))
(declare-function flycheck-count-errors "flycheck" (errors))

(defvar flycheck-mode)
(defvar flycheck-last-status-change)
(defvar flycheck-current-errors)
(defvar vc-mode)

(defun telephone-line-nerd-theme--protect-family (icon)
  "Wrap ICON in a display property preserving only its font family.
This prevents mode-line face application from losing the nerd-icon font."
  (if-let* ((face (and (stringp icon) (get-text-property 0 'face icon)))
            (family (and (listp face) (plist-get face :family))))
      (propertize icon 'display
                  (propertize (substring-no-properties icon)
                              'face (list :family family)))
    icon))

(telephone-line-defsegment* telephone-line-nerd-theme-flycheck-segment ()
  "Flycheck error/warning counts."
  (when (and (bound-and-true-p flycheck-mode)
             (eq flycheck-last-status-change 'finished))
    (if flycheck-current-errors
        (let-alist (flycheck-count-errors flycheck-current-errors)
          (string-trim
           (concat
            (when .error
              (propertize (format "%s %d " (telephone-line-nerd-theme--protect-family
                                            (nerd-icons-codicon "nf-cod-error")) .error) 'face 'error))
            (when .warning
              (propertize (format "%s %d" (telephone-line-nerd-theme--protect-family
                                           (nerd-icons-codicon "nf-cod-warning")) .warning) 'face 'warning)))))
      (propertize (telephone-line-nerd-theme--protect-family
                   (nerd-icons-codicon "nf-cod-check")) 'face 'success))))

(telephone-line-defsegment* telephone-line-nerd-theme-major-mode-segment ()
  "Major mode with nerd-icon."
  (let ((icon (telephone-line-nerd-theme--protect-family
               (nerd-icons-icon-for-mode major-mode))))
    (concat (if (stringp icon) (concat icon " ") "")
            (telephone-line-raw mode-name t))))

(telephone-line-defsegment* telephone-line-nerd-theme-info-segment ()
  "Git branch with icon."
  (when vc-mode
    (concat (telephone-line-nerd-theme--protect-family
             (nerd-icons-devicon "nf-dev-git_branch")) " "
            (replace-regexp-in-string "\\` *Git[-:@!?]" ""
                                      (telephone-line-raw vc-mode t)))))

(defun telephone-line-nerd-theme--fill-advice (args)
  "Add extra columns to compensate for wide nerd-icon glyphs."
  (cons (+ (car args) 2) (cdr args)))

;;;###autoload
(defun telephone-line-nerd-theme-setup ()
  "Apply the telephone-line-nerd-theme."
  (interactive)
  (setq telephone-line-primary-left-separator 'telephone-line-abs-left
        telephone-line-primary-right-separator 'telephone-line-abs-right
        telephone-line-secondary-left-separator 'telephone-line-abs-hollow-left
        telephone-line-secondary-right-separator 'telephone-line-abs-hollow-right)
  (setq telephone-line-lhs
        '((accent . (telephone-line-nerd-theme-info-segment))
          (nil    . (telephone-line-buffer-segment)))
        telephone-line-rhs
        '((nil    . (telephone-line-nerd-theme-flycheck-segment))
          (accent . (telephone-line-nerd-theme-major-mode-segment
                     telephone-line-position-segment))))
  (advice-add 'telephone-line-fill :filter-args
              #'telephone-line-nerd-theme--fill-advice)
  (telephone-line-mode 1))

(provide 'telephone-line-nerd-theme)
;;; telephone-line-nerd-theme.el ends here
