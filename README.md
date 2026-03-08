# telephone-line-nerd-theme

A [telephone-line](https://github.com/dbordak/telephone-line) theme featuring [nerd-icons](https://github.com/rainstormstudio/nerd-icons.el) integration for Emacs.

## Features

- **Flycheck status** — error/warning/info counts with nerd-icon glyphs
- **LSP server info** — server name and connection status
- **VC branch + project name** — progressively collapses when the window is narrow (full → no-project → icon-only → hidden), with tooltip fallback for hidden info
- **Major-mode icons** — nerd-icon prefix for the current major mode

All optional dependencies degrade gracefully to text labels when absent.

## Requirements

- Emacs 27.1+
- [telephone-line](https://github.com/dbordak/telephone-line) 0.5+

### Optional

- [nerd-icons](https://github.com/rainstormstudio/nerd-icons.el) — icon glyphs (falls back to text)
- [flycheck](https://www.flycheck.org/) — error/warning/info counts
- [lsp-mode](https://emacs-lsp.github.io/lsp-mode/) — LSP server name and status

## Installation

### With [elpaca](https://github.com/progfolio/elpaca)

```elisp
(use-package telephone-line-nerd-theme
  :ensure (:host github :repo "connormclaud/emacs-telephone-line-nerd-theme")
  :after (telephone-line nerd-icons)
  :demand t
  :config
  (telephone-line-nerd-theme-setup))
```

### Manual

Clone this repository and add it to your `load-path`:

```elisp
(add-to-list 'load-path "/path/to/emacs-telephone-line-nerd-theme")
(require 'telephone-line-nerd-theme)
(telephone-line-nerd-theme-setup)
```

## Customization

| Variable | Default | Description |
|---|---|---|
| `telephone-line-nerd-theme-primary-left-separator` | `telephone-line-abs-left` | Primary left separator |
| `telephone-line-nerd-theme-primary-right-separator` | `telephone-line-abs-right` | Primary right separator |
| `telephone-line-nerd-theme-secondary-left-separator` | `telephone-line-abs-hollow-left` | Secondary left separator |
| `telephone-line-nerd-theme-secondary-right-separator` | `telephone-line-abs-hollow-right` | Secondary right separator |
| `telephone-line-nerd-theme-fill-extra-reserve` | `2` | Extra characters reserved for nerd-icons width compensation |

## Teardown

To remove the theme and deactivate telephone-line:

```elisp
(telephone-line-nerd-theme-teardown)
```

## License

GPL-3.0 — see [LICENSE](LICENSE).
