;;; telephone-line-nerd-theme.el --- Nerd-icons-enhanced telephone-line theme -*- lexical-binding: t; -*-

;; Copyright (C) 2025 ConnorMcLaud

;; Author: ConnorMcLaud
;; URL: https://github.com/connormclaud/emacs-telephone-line-nerd-theme
;; Version: 0.1.0
;; Keywords: convenience mode-line
;; Package-Requires: ((emacs "27.1") (telephone-line "0.5"))

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; A telephone-line theme featuring nerd-icons integration for flycheck
;; status, LSP server info, VC branch with project name (progressively
;; collapsing when space is tight), and major-mode icons.
;;
;; Optional dependencies (gracefully degraded when absent):
;;   - nerd-icons: icon glyphs (falls back to text labels)
;;   - flycheck: error/warning/info counts in modeline
;;   - lsp-mode: LSP server name and status
;;
;; Usage:
;;   (require 'telephone-line-nerd-theme)
;;   (telephone-line-nerd-theme-setup)

;;; Code:

(require 'telephone-line)
(require 'cl-lib)

;; Optional dependency declarations (suppress byte-compiler warnings)
(declare-function nerd-icons-codicon "nerd-icons" (icon-name &rest args))
(declare-function nerd-icons-devicon "nerd-icons" (icon-name &rest args))
(declare-function nerd-icons-icon-for-mode "nerd-icons" (mode &rest args))
(declare-function flycheck-count-errors "flycheck" (errors))
(declare-function lsp-workspaces "lsp-mode" ())
(declare-function lsp--workspace-client "lsp-mode" (workspace))
(declare-function lsp--client-server-id "lsp-mode" (client))
(declare-function lsp--workspace-status "lsp-mode" (workspace))
(declare-function project-current "project" (&optional maybe-prompt directory))
(declare-function project-root "project" (project))

(defvar flycheck-mode)
(defvar flycheck-last-status-change)
(defvar flycheck-current-errors)
(defvar lsp-mode)
(defvar vc-mode)

;;; Customization

(defgroup telephone-line-nerd-theme nil
  "Nerd-icons-enhanced telephone-line theme."
  :prefix "telephone-line-nerd-theme-"
  :group 'telephone-line)

(defcustom telephone-line-nerd-theme-primary-left-separator
  'telephone-line-abs-left
  "Primary left separator."
  :type 'symbol
  :group 'telephone-line-nerd-theme)

(defcustom telephone-line-nerd-theme-primary-right-separator
  'telephone-line-abs-right
  "Primary right separator."
  :type 'symbol
  :group 'telephone-line-nerd-theme)

(defcustom telephone-line-nerd-theme-secondary-left-separator
  'telephone-line-abs-hollow-left
  "Secondary left separator."
  :type 'symbol
  :group 'telephone-line-nerd-theme)

(defcustom telephone-line-nerd-theme-secondary-right-separator
  'telephone-line-abs-hollow-right
  "Secondary right separator."
  :type 'symbol
  :group 'telephone-line-nerd-theme)

(defcustom telephone-line-nerd-theme-fill-extra-reserve 2
  "Extra characters reserved in `telephone-line-fill' for nerd-icons width.
Set to 0 to disable compensation."
  :type 'integer
  :group 'telephone-line-nerd-theme)

;;; Icon shield helper (must precede segments that use it)

(defun telephone-line-nerd-theme--icon-shield (icon)
  "Wrap ICON in a display property to preserve its face through :propertize."
  (when (and icon (stringp icon) (not (string-empty-p icon)))
    (propertize (make-string (max 1 (string-width icon)) ?*)
                'display icon)))

;;; Segments

(telephone-line-defsegment* telephone-line-nerd-theme-flycheck-segment ()
  "Compact icon-based flycheck error/warning/info counts."
  (when (bound-and-true-p flycheck-mode)
    (pcase flycheck-last-status-change
      ('finished
       (if flycheck-current-errors
           (let-alist (flycheck-count-errors flycheck-current-errors)
             (string-trim
              (concat
               (when (and .error (> .error 0))
                 (propertize (format "%s %d "
                                     (if (fboundp 'nerd-icons-codicon)
                                         (nerd-icons-codicon "nf-cod-error")
                                       "E")
                                     .error)
                             'face 'error))
               (when (and .warning (> .warning 0))
                 (propertize (format "%s %d "
                                     (if (fboundp 'nerd-icons-codicon)
                                         (nerd-icons-codicon "nf-cod-warning")
                                       "W")
                                     .warning)
                             'face 'warning))
               (when (and .info (> .info 0))
                 (propertize (format "%s %d"
                                     (if (fboundp 'nerd-icons-codicon)
                                         (nerd-icons-codicon "nf-cod-info")
                                       "I")
                                     .info)
                             'face 'success)))))
         (propertize (if (fboundp 'nerd-icons-codicon)
                         (nerd-icons-codicon "nf-cod-check")
                       "OK")
                     'face 'success)))
      ('running "*")
      ('errored (propertize "!" 'face 'error))
      ('interrupted "")
      ('no-checker "")
      ('not-checked "")
      ('suspicious "?"))))

(telephone-line-defsegment* telephone-line-nerd-theme-lsp-segment ()
  "LSP server name and connection status."
  (when (bound-and-true-p lsp-mode)
    (if-let* ((workspaces (lsp-workspaces))
              (ws (car workspaces))
              (server-id (symbol-name
                          (lsp--client-server-id
                           (lsp--workspace-client ws))))
              (status (lsp--workspace-status ws)))
        (propertize
         (concat (if (fboundp 'nerd-icons-codicon)
                     (concat (nerd-icons-codicon "nf-cod-radio_tower") " ")
                   "LSP:")
                 server-id
                 (unless (eq status 'initialized)
                   (format "[%s]" status)))
         'face (if (eq status 'initialized) 'success 'warning))
      (propertize (concat (if (fboundp 'nerd-icons-codicon)
                              (nerd-icons-codicon "nf-cod-radio_tower")
                            "LSP")
                          " ?")
                  'face 'shadow))))

(telephone-line-defsegment* telephone-line-nerd-theme-major-mode-segment ()
  "Major mode name with nerd-icon prefix."
  (let ((icon (when (fboundp 'nerd-icons-icon-for-mode)
                (telephone-line-nerd-theme--icon-shield
                 (nerd-icons-icon-for-mode major-mode)))))
    (concat (if (and icon (not (symbolp icon)))
                (concat icon " ")
              "")
            (telephone-line-raw mode-name t))))

;;; Helpers

(defun telephone-line-nerd-theme--vc-parts ()
  "Return (ICON . BRANCH) for current VC state, or nil."
  (when vc-mode
    (when-let* ((raw (telephone-line-raw vc-mode t)))
      (cons (condition-case nil
                (when (fboundp 'nerd-icons-devicon)
                  (telephone-line-nerd-theme--icon-shield
                   (nerd-icons-devicon "nf-dev-git_branch")))
              (error nil))
            (string-trim
             (replace-regexp-in-string
              "\\` *\\(Git\\|Hg\\|SVN\\|Bzr\\)[-:@!?]" "" raw))))))

(defun telephone-line-nerd-theme--lhs-room ()
  "Characters available for LHS accent segments (VC + project)."
  (let* ((rhs-parts (delq nil (list
                               (ignore-errors
                                 (funcall (telephone-line-nerd-theme-flycheck-segment) 'mode-line))
                               (ignore-errors
                                 (funcall (telephone-line-nerd-theme-lsp-segment) 'mode-line))
                               (ignore-errors
                                 (funcall (telephone-line-nerd-theme-major-mode-segment) 'mode-line))
                               (format-mode-line mode-line-position))))
         (rhs-w (cl-loop for p in rhs-parts
                         when (stringp p) sum (string-width p)))
         (buf-w (string-width
                 (format-mode-line mode-line-buffer-identification))))
    (- (window-width) rhs-w buf-w 12)))

;;; Composite segments

(telephone-line-defsegment* telephone-line-nerd-theme-info-segment ()
  "VC branch + project name, progressively collapses when space is tight.
Full -> no-project -> icon-only -> hidden."
  (when-let* ((parts (telephone-line-nerd-theme--vc-parts)))
    (let* ((icon (car parts))
           (branch (cdr parts))
           (proj (when-let* ((p (project-current)))
                   (file-name-nondirectory
                    (directory-file-name (project-root p)))))
           (full (concat (when icon (concat icon " ")) branch
                         (when proj (concat " " proj))))
           (no-proj (concat (when icon (concat icon " ")) branch))
           (room (telephone-line-nerd-theme--lhs-room)))
      (cond
       ((and proj (>= room (string-width full))) full)
       ((>= room (string-width no-proj)) no-proj)
       ((and icon (>= room 2)) icon)))))

(telephone-line-defsegment* telephone-line-nerd-theme-buffer-segment ()
  "Buffer name with tooltip showing any hidden LHS info (branch/project)."
  (let* ((buf (telephone-line-raw mode-line-buffer-identification t))
         (room (telephone-line-nerd-theme--lhs-room))
         (vc-parts (telephone-line-nerd-theme--vc-parts))
         (branch (cdr vc-parts))
         (icon (car vc-parts))
         (no-proj (when vc-parts
                    (concat (when icon (concat icon " ")) branch)))
         (proj (when-let* ((p (project-current)))
                 (file-name-nondirectory
                  (directory-file-name (project-root p)))))
         (full (when vc-parts
                 (concat no-proj (when proj (concat " " proj)))))
         (branch-hidden (and vc-parts
                             (< room (string-width (or no-proj "")))))
         (proj-hidden (and proj vc-parts
                           (< room (string-width (or full "")))))
         (tip (when (or branch-hidden proj-hidden)
                (concat
                 (when branch-hidden
                   (concat "Branch: " branch "\n"))
                 (when proj-hidden
                   (concat "Project: " proj))))))
    (if tip
        (propertize buf 'help-echo tip 'mouse-face 'mode-line-highlight)
      buf)))

;;; Fill compensation advice

(defun telephone-line-nerd-theme--fill-advice (args)
  "Add extra reserve to compensate for nerd-icons display width.
ARGS is the argument list passed to `telephone-line-fill'."
  (cons (+ (car args) telephone-line-nerd-theme-fill-extra-reserve) (cdr args)))

;;; Setup / teardown

;;;###autoload
(defun telephone-line-nerd-theme-setup ()
  "Apply the telephone-line-nerd-theme configuration.
Sets separators, segment layout, and activates `telephone-line-mode'."
  (interactive)
  (setq telephone-line-primary-left-separator
        telephone-line-nerd-theme-primary-left-separator
        telephone-line-primary-right-separator
        telephone-line-nerd-theme-primary-right-separator
        telephone-line-secondary-left-separator
        telephone-line-nerd-theme-secondary-left-separator
        telephone-line-secondary-right-separator
        telephone-line-nerd-theme-secondary-right-separator)

  (setq telephone-line-lhs
        '((accent . (telephone-line-nerd-theme-info-segment))
          (nil    . (telephone-line-nerd-theme-buffer-segment)))
        telephone-line-rhs
        '((nil    . (telephone-line-nerd-theme-flycheck-segment
                     telephone-line-nerd-theme-lsp-segment))
          (accent . (telephone-line-nerd-theme-major-mode-segment
                     telephone-line-position-segment))))

  (when (> telephone-line-nerd-theme-fill-extra-reserve 0)
    (advice-add 'telephone-line-fill :filter-args
                #'telephone-line-nerd-theme--fill-advice))

  (telephone-line-mode 1))

(defun telephone-line-nerd-theme-teardown ()
  "Remove the telephone-line-nerd-theme configuration.
Removes fill advice and deactivates `telephone-line-mode'."
  (interactive)
  (advice-remove 'telephone-line-fill #'telephone-line-nerd-theme--fill-advice)
  (telephone-line-mode -1))

(provide 'telephone-line-nerd-theme)
;;; telephone-line-nerd-theme.el ends here
