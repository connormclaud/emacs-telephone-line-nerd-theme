;;; test-telephone-line-nerd-theme.el --- ERT tests -*- lexical-binding: t; -*-

;;; Code:

(require 'ert)

;; ---------- Mocks ----------

(defun telephone-line-raw (str &optional trim)
  (let ((s (if (stringp str) str (format-mode-line str))))
    (if trim (string-trim s) s)))

(defmacro telephone-line-defsegment* (name _args &rest body)
  (let ((doc (when (stringp (car body)) (pop body))))
    `(defun ,name ()
       ,@(when doc (list doc))
       (lambda (_face) ,@body))))

(defun nerd-icons-devicon (_name) "XX")
(defun nerd-icons-codicon (_name) "XX")
(defun nerd-icons-icon-for-mode (_mode) "XX")

(defvar vc-mode nil)
(defvar flycheck-mode nil)
(defvar flycheck-last-status-change nil)
(defvar flycheck-current-errors nil)
(defvar mode-name "Python")
(defvar major-mode 'python-mode)

(defun format-mode-line (spec &optional _face _window _buffer)
  (cond
   ((null spec) "")
   ((stringp spec) spec)
   ((and (listp spec) (eq (car spec) :propertize))
    (format-mode-line (cadr spec)))
   ((listp spec)
    (mapconcat #'format-mode-line spec ""))
   (t (format "%s" spec))))

(provide 'telephone-line)
(provide 'nerd-icons)

;; ---------- Load package ----------

(load (expand-file-name "telephone-line-nerd-theme"
                        (file-name-directory (or load-file-name
                                                 buffer-file-name
                                                 default-directory)))
      nil t)

;; ---------- Helpers ----------

(defun test--invoke (seg-fn)
  (funcall (funcall seg-fn) 'mode-line))

;; ---------- Tests ----------

(ert-deftest test-info-git-dash ()
  (let ((vc-mode " Git-main"))
    (should (string-match-p "main" (format-mode-line
                                    (test--invoke #'telephone-line-nerd-theme-info-segment))))))

(ert-deftest test-info-git-colon ()
  (let ((vc-mode " Git:feature"))
    (should (string-match-p "feature" (format-mode-line
                                       (test--invoke #'telephone-line-nerd-theme-info-segment))))))

(ert-deftest test-info-no-vc ()
  (let ((vc-mode nil))
    (should (null (test--invoke #'telephone-line-nerd-theme-info-segment)))))

(ert-deftest test-flycheck-clean ()
  (let ((flycheck-mode t)
        (flycheck-last-status-change 'finished)
        (flycheck-current-errors nil))
    (should (stringp (test--invoke #'telephone-line-nerd-theme-flycheck-segment)))))

(ert-deftest test-flycheck-off ()
  (let ((flycheck-mode nil))
    (should (null (test--invoke #'telephone-line-nerd-theme-flycheck-segment)))))

(ert-deftest test-major-mode ()
  (let ((mode-name "Python")
        (major-mode 'python-mode))
    (should (string-match-p "Python" (test--invoke #'telephone-line-nerd-theme-major-mode-segment)))))

(ert-deftest test-flycheck-errors-and-warnings ()
  (let ((flycheck-mode t)
        (flycheck-last-status-change 'finished)
        (flycheck-current-errors '(dummy)))
    (cl-letf (((symbol-function 'flycheck-count-errors)
               (lambda (_errs) '((error . 3) (warning . 5)))))
      (let ((result (test--invoke #'telephone-line-nerd-theme-flycheck-segment)))
        (should (stringp result))
        (should (string-match-p "3" result))
        (should (string-match-p "5" result))
        (should-not (string-match-p "  " result))))))

(ert-deftest test-protect-family-preserves-family ()
  (let* ((icon (propertize "X" 'face '(:family "Nerd Font" :foreground "red")))
         (spec (telephone-line-nerd-theme--protect-family icon)))
    (should (eq (car spec) :propertize))
    (should (equal (cadr spec) "X"))
    (let ((face (plist-get (cddr spec) 'face)))
      (should (equal (plist-get face :family) "Nerd Font"))
      (should (null (plist-get face :foreground))))))

(ert-deftest test-protect-family-passthrough-no-face ()
  (should (equal (telephone-line-nerd-theme--protect-family "XX") "XX")))

;;; test-telephone-line-nerd-theme.el ends here
