;;; test-telephone-line-nerd-theme.el --- ERT tests -*- lexical-binding: t; -*-

;;; Commentary:
;; Tests for telephone-line-nerd-theme: collapse logic, overflow safety,
;; tooltip behaviour, VC parsing, and icon-shield correctness.

;;; Code:

(require 'cl-lib)
(require 'ert)

;; ---------- Mocks ----------

;; Mock telephone-line-raw: strip text properties, optionally trim
(defun telephone-line-raw (str &optional trim)
  (let ((s (if (stringp str) str (format-mode-line str))))
    (if trim (string-trim s) s)))

;; Mock telephone-line-defsegment* — expand to a simple defun returning a lambda
;; This matches the real macro expansion: (defun NAME () (lambda (face) BODY))
(defmacro telephone-line-defsegment* (name _args &rest body)
  (let ((doc (when (stringp (car body)) (pop body))))
    `(defun ,name ()
       ,@(when doc (list doc))
       (lambda (_face) ,@body))))

;; Mock nerd-icons — use fixed 2-char-wide placeholders
(defun nerd-icons-devicon (_name) "XX")
(defun nerd-icons-codicon (_name) "XX")
(defun nerd-icons-icon-for-mode (_mode) "XX")

;; Mock vc-mode, project, flycheck, lsp, buffer name, position
(defvar vc-mode nil)
(defvar flycheck-mode nil)
(defvar flycheck-last-status-change nil)
(defvar flycheck-current-errors nil)
(defvar lsp-mode nil)
(defvar mode-name "Python")
(defvar major-mode 'python-mode)
(defvar mode-line-buffer-identification '("test.py"))
(defvar mode-line-position '(" 30:5"))
(defvar test-window-width 120)

;; Mock window-width
(defun window-width (&optional _window _pixelwise)
  test-window-width)

;; Mock project-current / project-root
(defun project-current (&optional _maybe-prompt _directory)
  '(vc . "/home/user/dotemacs/"))

(defun project-root (proj)
  (cdr proj))

;; Mock format-mode-line
(defun format-mode-line (spec &optional _face _window _buffer)
  (if (stringp spec)
      spec
    (if (listp spec)
        (car spec)
      (format "%s" spec))))

;; ---------- Load package under test ----------

(load (expand-file-name "telephone-line-nerd-theme"
                        (file-name-directory (or load-file-name
                                                 buffer-file-name
                                                 default-directory)))
      nil t)

;; ---------- Test helpers ----------

(defun test--invoke-segment (seg-fn)
  "Invoke a telephone-line segment function, returning the rendered string."
  (funcall (funcall seg-fn) 'mode-line))

(defun test--segment-width (seg)
  "Return the display width of segment SEG (string or nil)."
  (if (and seg (stringp seg))
      (string-width seg)
    0))

(defun test--lhs-content-width ()
  "Total LHS content width (info + buffer segments, no padding/separators)."
  (+ (test--segment-width (test--invoke-segment #'telephone-line-nerd-theme-info-segment))
     (test--segment-width (test--invoke-segment #'telephone-line-nerd-theme-buffer-segment))))

(defun test--rhs-content-width ()
  "Total RHS content width."
  (+ (test--segment-width (ignore-errors (test--invoke-segment #'telephone-line-nerd-theme-flycheck-segment)))
     (test--segment-width (ignore-errors (test--invoke-segment #'telephone-line-nerd-theme-lsp-segment)))
     (test--segment-width (test--invoke-segment #'telephone-line-nerd-theme-major-mode-segment))
     (string-width (format-mode-line mode-line-position))))

;; ---------- Test setup ----------

(defun test--setup-scenario ()
  "Set up: Python file in git repo, branch main, project dotemacs, flycheck clean, no LSP."
  (setq vc-mode " Git-main"
        flycheck-mode t
        flycheck-last-status-change 'finished
        flycheck-current-errors nil
        lsp-mode nil
        mode-name "Python"
        major-mode 'python-mode
        mode-line-buffer-identification '("test.py")
        mode-line-position '(" 30:5")))

;; ---------- Tests ----------

(ert-deftest test-no-overflow ()
  "Info segment never causes overflow."
  (test--setup-scenario)
  (let ((overhead 12)
        (failures nil))
    (setq test-window-width 30)
    (let ((min-content (+ (test--segment-width (test--invoke-segment #'telephone-line-nerd-theme-buffer-segment))
                          (test--rhs-content-width)
                          overhead)))
      (dotimes (i 271)
        (let* ((w (+ i 30))
               (info-w (progn (setq test-window-width w)
                              (test--segment-width (test--invoke-segment #'telephone-line-nerd-theme-info-segment))))
               (total (+ min-content info-w)))
          (when (and (>= w min-content)
                     (> total w))
            (push (format "width=%d: info=%d min=%d total=%d" w info-w min-content total)
                  failures)))))
    (should (null failures))))

(ert-deftest test-monotonic-collapse ()
  "LHS content width at width W is <= LHS content width at width W+1."
  (test--setup-scenario)
  (let ((widths nil))
    (dotimes (i 271)
      (let ((w (+ i 30)))
        (setq test-window-width w)
        (push (cons w (test--lhs-content-width)) widths)))
    (setq widths (nreverse widths))
    (let ((failures nil)
          (prev (cdar widths)))
      (dolist (pair (cdr widths))
        (when (< (cdr pair) prev)
          (push (format "width=%d: lhs=%d < prev-lhs=%d" (car pair) (cdr pair) prev)
                failures))
        (setq prev (cdr pair)))
      (should (null failures)))))

(ert-deftest test-rhs-stable ()
  "RHS content is identical at all window widths."
  (test--setup-scenario)
  (setq test-window-width 300)
  (let ((reference-rhs (test--rhs-content-width))
        (failures nil))
    (dotimes (i 271)
      (let* ((w (+ i 30))
             (rhs (progn (setq test-window-width w) (test--rhs-content-width))))
        (when (/= rhs reference-rhs)
          (push (format "width=%d: rhs=%d != reference=%d" w rhs reference-rhs)
                failures))))
    (should (null failures))))

(ert-deftest test-full-at-wide ()
  "At width 300, all segments are visible: info includes branch + project."
  (test--setup-scenario)
  (setq test-window-width 300)
  (let ((info (test--invoke-segment #'telephone-line-nerd-theme-info-segment)))
    (should (stringp info))
    (should (string-match-p "main" info))
    (should (string-match-p "dotemacs" info))))

(ert-deftest test-minimal-at-narrow ()
  "At width 30, info segment is nil (hidden), only buffer + RHS remain."
  (test--setup-scenario)
  (setq test-window-width 30)
  (let ((info (test--invoke-segment #'telephone-line-nerd-theme-info-segment)))
    (should (null info))))

(ert-deftest test-progressive-collapse-levels ()
  "Info segment has at least 3 distinct states: full, partial, hidden."
  (test--setup-scenario)
  (let ((states nil))
    (dotimes (i 271)
      (setq test-window-width (+ i 30))
      (let ((info (test--invoke-segment #'telephone-line-nerd-theme-info-segment)))
        (push info states)))
    (setq states (delete-dups states))
    (should (member nil states))
    (should (>= (length states) 3))))

(ert-deftest test-tooltip-when-collapsed ()
  "Buffer segment has tooltip when info is partially or fully hidden."
  (test--setup-scenario)
  ;; Narrow: branch hidden
  (setq test-window-width 30)
  (let* ((buf (test--invoke-segment #'telephone-line-nerd-theme-buffer-segment))
         (tip (get-text-property 0 'help-echo buf)))
    (should (stringp tip))
    (should (string-match-p "Branch:" tip)))
  ;; Find a width where project is hidden but branch is visible
  (let ((proj-hidden-width nil))
    (cl-loop for w downfrom 300 to 30
             do (setq test-window-width w)
             (let ((info (test--invoke-segment #'telephone-line-nerd-theme-info-segment)))
               (when (and info (not (string-match-p "dotemacs" info)))
                 (setq proj-hidden-width w)
                 (cl-return))))
    (when proj-hidden-width
      (setq test-window-width proj-hidden-width)
      (let* ((buf (test--invoke-segment #'telephone-line-nerd-theme-buffer-segment))
             (tip (get-text-property 0 'help-echo buf)))
        (should (stringp tip))
        (should (string-match-p "Project:" tip))))))

(ert-deftest test-no-tooltip-when-full ()
  "Buffer segment has no tooltip when all info is visible."
  (test--setup-scenario)
  (setq test-window-width 300)
  (let* ((buf (test--invoke-segment #'telephone-line-nerd-theme-buffer-segment))
         (tip (get-text-property 0 'help-echo buf)))
    (should (null tip))))

(ert-deftest test-vc-parts-nil-when-no-vc ()
  "vc-mode nil → vc-parts returns nil."
  (let ((vc-mode nil))
    (should (null (telephone-line-nerd-theme--vc-parts)))))

(ert-deftest test-vc-parts-git-dash ()
  "Git- (up-to-date) separator parsed correctly."
  (let* ((vc-mode " Git-main")
         (parts (telephone-line-nerd-theme--vc-parts)))
    (should parts)
    (should (equal (cdr parts) "main"))))

(ert-deftest test-vc-parts-git-colon ()
  "Git: (modified) separator parsed correctly."
  (let* ((vc-mode " Git:main")
         (parts (telephone-line-nerd-theme--vc-parts)))
    (should parts)
    (should (equal (cdr parts) "main"))))

(ert-deftest test-vc-parts-git-at ()
  "Git@ (added) separator parsed correctly."
  (let* ((vc-mode " Git@main")
         (parts (telephone-line-nerd-theme--vc-parts)))
    (should parts)
    (should (equal (cdr parts) "main"))))

(ert-deftest test-vc-parts-git-bang ()
  "Git! (conflict) separator parsed correctly."
  (let* ((vc-mode " Git!main")
         (parts (telephone-line-nerd-theme--vc-parts)))
    (should parts)
    (should (equal (cdr parts) "main"))))

(ert-deftest test-vc-parts-git-question ()
  "Git? (missing) separator parsed correctly."
  (let* ((vc-mode " Git?main")
         (parts (telephone-line-nerd-theme--vc-parts)))
    (should parts)
    (should (equal (cdr parts) "main"))))

(ert-deftest test-flycheck-interrupted-empty ()
  "Flycheck interrupted returns empty string."
  (let ((flycheck-mode t)
        (flycheck-last-status-change 'interrupted)
        (flycheck-current-errors nil))
    (should (equal (test--invoke-segment #'telephone-line-nerd-theme-flycheck-segment) ""))))

(ert-deftest test-icon-shield-preserves-display ()
  "Shielded icon has display property and correct carrier width."
  (let* ((icon (propertize "XX" 'face '(:family "Symbols Nerd Font Mono")))
         (shielded (telephone-line-nerd-theme--icon-shield icon)))
    (should (stringp shielded))
    (should (equal (get-text-property 0 'display shielded) icon))
    (should (= (string-width shielded) (string-width icon)))))

(ert-deftest test-icon-shield-nil-passthrough ()
  "nil, empty, and non-string inputs return nil."
  (should (null (telephone-line-nerd-theme--icon-shield nil)))
  (should (null (telephone-line-nerd-theme--icon-shield "")))
  (should (null (telephone-line-nerd-theme--icon-shield 42))))

;;; test-telephone-line-nerd-theme.el ends here
