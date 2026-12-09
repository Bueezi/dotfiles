(require "helix/editor.scm")
(require "helix/misc.scm")
(require "helix/keymaps.scm")
(require "smooth-scroll/smooth-scroll.scm")
(require (prefix-in navigator. "tmux-navigator/navigator.scm"))

; Here, not in config.toml: Helix without plugins rejects unknown commands there
(keymap (global)
  (normal
    (C-d ":half-page-down-smooth")
    (C-u ":half-page-up-smooth")
    (pagedown ":page-down-smooth")
    (pageup ":page-up-smooth")
    (- ":open-oil")
    (A-h ":navigator.move-left")
    (A-j ":navigator.move-down")
    (A-k ":navigator.move-up")
    (A-l ":navigator.move-right"))
  (insert
    (A-h ":navigator.move-left")
    (A-j ":navigator.move-down")
    (A-k ":navigator.move-up")
    (A-l ":navigator.move-right")))

; Loaded on first use: it adds 0.14 s to every start
(define (open-oil)
  (eval-string "(require \"oil/oil.scm\")
    (define oil-keys (deep-copy-global-keybindings))
    (merge-keybindings oil-keys
      (hash \"normal\" (hash \"-\" \":oil-up\" \"ret\" \":oil-enter\" \"C-s\" \":oil-save\")))
    (set-global-buffer-or-extension-keymap (hash OIL-BUFFER-NAME oil-keys))
    (oil-configure! #false #true)
    (oil)"))
(provide open-oil)

; Discord presence
(define presence
  (let ([cmd (command "python3" (list "-I" (string-append (env-var "HOME") "/.config/helix/presence.py")))])
    (set-piped-stdout! cmd)
    (Ok->value (spawn-process cmd))))
(define presence-in (child-stdin presence))
(define (show-presence . _)
  (enqueue-thread-local-callback-with-delay 100
    (lambda ()
      (let ([path (editor-document->path (editor->doc-id (editor-focus)))])
        (when path
          (write-string (string-append (to-string path) "\n") presence-in)
          (flush-output-port presence-in))))))
(register-hook 'document-opened show-presence)
(register-hook 'document-focus-lost show-presence)
(show-presence)
