;j;; FILENAME.el --- DESCRIPTION -*- no-byte-compile: t; lexical-binding: t; -*-


;; #######################################################################################################
;;  * VERTICO-POSFRAME. : modifié manuellement le package (voir vertico-posframe-max-width)
;;  * company = installer manuellement ?
;;  * undo-fu markdown-indent-mode
;;  * compile-angel + markdown-mode = s'installent automatiquement via ce fichier (activer markdown la 1ère fois)
;;  * autorevert recentf savehist saveplace = semblent installés par défaut
;; #######################################################################################################
;; MINIMAL-EMACS

;; Native compilation enhances Emacs performance by converting Elisp code into
;; native machine code, resulting in faster execution and improved
;; responsiveness.

;; Ensure adding the following compile-angel code at the very beginning
;; of your `~/.emacs.d/post-init.el` file, before all other packages.


(use-package compile-angel
:demand t
:ensure t
:custom
;; Set `compile-angel-verbose` to nil to suppress output from compile-angel.
;; Drawback: The minibuffer will not display compile-angel's actions.
(compile-angel-verbose t))

(message ">>>  post-init LOADING  <<<")


(defvar elpa-dir
  (expand-file-name "elpa/" user-emacs-directory))

;; In Emacs, customization variables modified via the UI (e.g., M-x customize)
;; are typically stored in a separate file, commonly named 'custom.el'. To
;; ensure these settings are loaded during Emacs initialization, it is necessary
;; to explicitly load this file if it exists.
(load custom-file 'noerror 'no-message)
;; ###########################################################################################
;; ##############       IBUFFER      #########################################################
;; ###########################################################################################

;; QUESTIONS
;; * fichiers répondant à 2 filtres : à la fois org et dans notes ?? priorité chronologique
;;    => ex pour eshell = à la fois "starred-name" et "name" 
;; * différence entre "name" et "filename" ?
;; * expansion des variables de paths ?
;; * masquer les groupes vides 

;; Add a saved filter group to apply to your Ibuffer menu
(defvar my-dir "/home/vvmint/.emacs.d/*")
(setq my-dir "/home/vvmint/.emacs.d/*")
(format "%s" my-dir)
(setq ibuffer-show-empty-filter-groups nil)
(setq ibuffer-saved-filter-groups
      '(("Home"        
         ("Dirs" (mode . dired-mode))
         ("Emacs cfg"  (or (name . "custom") (name . "post-init") (name . "pre-early" )))                
         ("Elpa" (and (file-extension . "el") (filename . "/home/vvmint/.emacs.d/elpa.*")))        
         ("El" (or (file-extension . "el") (name . ".+el.gz") ))
         ("Scripts" (or (file-extension . "sh") (file-extension . "py") ))
         ("NOTES" (filename . "/home/vvmint/Documents/NOTES/*"))
         ("Shell" (name . "\\*.*shell.+"))       	        
         ("*" (starred-name))       	        
         )))

(add-hook 'ibuffer-mode-hook
    	  (lambda ()
    	    (ibuffer-switch-to-saved-filter-groups "Home")))
(add-hook 'ibuffer-mode-hook
    	  (lambda ()
    	    (setq  ibuffer-auto-mode t)))




;; #################################################################################
;; #######         PERSPECTIVE         #############################################
;; #################################################################################

(use-package perspective
  :custom
  (persp-mode-prefix-key (kbd "s-p"))  ; pick your own prefix key here
  :config
  
  (setq persp-state-default-file (expand-file-name "perspective" user-emacs-directory));
  (setq persp-show-modestring 'header)
  (setq persp-frame-global-perspective-include-scratch-buffer nil)
  :init
  (persp-mode))

(customize-set-variable 'display-buffer-base-action
  '((display-buffer-reuse-window display-buffer-same-window)
    (reusable-frames . t)))
(customize-set-variable 'even-window-sizes nil)     ; avoid resizing

;;--------- VV CUSTOM IBUFFER (panneau latéral) -----------------------------------

(add-hook 'after-init-hook #'vv-charge-persp)
(add-hook 'persp-before-switch-hook #'vv-del-ibuf)

(add-hook 'kill-emacs-hook #'vv-close-persp)

(defun vv-charge-persp ()
  "Pour `after-init-hook'  : perspective-mode est activé via use-package mais ne charge pas la session automatiquement"
  (persp-state-load (expand-file-name "perspective" user-emacs-directory))
  ;; Collapse any restored window tree to a single window: the canonical
  ;; layout [main][ibuffer sidebar] is rebuilt explicitly just below.
  (mapc (lambda (w) (set-window-dedicated-p w nil)) (window-list))
  (delete-other-windows)
  ;; Sequential, deterministic startup -- everything explicit, no extra
  ;; hooks, no `initial-buffer-choice', no retry timers:
  ;;   1. perspective buffers (above)
  ;;   2. canonical ibuffer sidebar  (vv-charge-persp-ibuff)
  ;;   3. start screen LAST, main window (vv-start-screen)
  (vv-charge-persp-ibuff)
  (vv-start-screen)
  (add-hook 'persp-switch-hook #'vv-charge-persp-ibuff)
    )

(defun vv-close-persp ()
  "Détruire la fenêtre du buffer étoilé (évite fenêtre vide au démarrage)"
  ;; (message (format "--> %s" (persp-current-name)))
  (dolist  (p-nom (persp-names))
    (message  p-nom )
    (persp-switch p-nom)
    (vv-del-ibuf))  
  (persp-switch "main") ;; recrée un ibuffer => on doit re-détruire
  (vv-del-ibuf)
  (while (setq w (window-in-direction 'up nil t))
    (select-window w))
  (while (setq w (window-in-direction 'right nil t))
    (select-window w))
  (persp-state-save)
  )

(defun vv--biggest-window ()
  "Return the largest live window of the current frame, or nil."
  (let ((wins (delq nil (mapcar (lambda (w) (and (window-live-p w) w))
                                (window-list)))))
    (when wins
      (car (sort wins (lambda (a b)
                        (> (* (window-width a) (window-height a))
                           (* (window-width b) (window-height b)))))))))

(defun vv-charge-persp-ibuff ()
  "Show *Ibuffer* in a small window right (or below if narrow).
Explicit window handling: after running `ibuffer', the buffer is FORCED
into the side window with `set-window-buffer'.  The sidebar is thus
immune to whatever display logic `ibuffer'/`pop-to-buffer' picked --
the old code relied on the selected window, which is how the start
screen ended up in the sidebar."
  (interactive)
  (message "vv-charge-persp-ibuff")
  (vv-del-ibuf)
  (let ((main (vv--biggest-window)))
    (when main (select-window main)))
  (if (> (window-width) 50)
      (progn
        (split-window-right)
        (let ((side (window-in-direction 'right)))
          (when side
            (select-window side)
            (condition-case nil
                (progn (ibuffer) (persp-ibuffer nil))
              (error nil))
            ;; Force *Ibuffer* into THIS window, whatever happened above,
            ;; then minimize it (minimize-window acts on the SELECTED
            ;; window, so select the side window first).
            (set-window-buffer side (get-buffer-create "*Ibuffer*"))
            (select-window side)
            (minimize-window))))
    (progn
      (split-window-below)
      (let ((side (window-in-direction 'below)))
        (when side
          (select-window side)
          (condition-case nil
              (progn (ibuffer t) (persp-ibuffer nil))
            (error nil))
          (set-window-buffer side (get-buffer-create "*Ibuffer*")))))))
  
(defun vv-del-ibuf ()
  (if (get-buffer-window "*Ibuffer*")
      (delete-window (get-buffer-window "*Ibuffer*")))
  )
          

;; #################################################################################
;; #######         VV-FOCUS-LARGE       ############################################
;; #################################################################################


(add-hook 'window-selection-change-functions #'vv-focus-large)

(defun vv-focus-large (a)   
  (if
      (not
       (or
        (> (window-width) vv-enlarge-thresh)
        (string-match  "*$"
                       (format "%s" (window-buffer (selected-window))))))
      (enlarge-window-horizontally vv-enlarge-delta)))


(defun vv-enlarge ()
  (interactive)
  (enlarge-window-horizontally vv-enlarge-delta) )


;; #################################################################################
;; #######         DEDICATED VV-MODELINE / HEADLINE         ########################
;; #################################################################################
;; https://protesilaos.com/codelog/2023-07-29-emacs-custom-modeline-tutorial/


(setq mode-line-format nil)
(kill-local-variable 'mode-line-format)
(force-mode-line-update) ;; important !

(setq header-line-format nil)
(kill-local-variable 'header-line-format)

(setq-default header-line-format
      '("%e"
        my-modeline-buffer-name
        "  "
        vv-modeline
        "  "
        mode-line-misc-info 
        ))
(put 'header-line-format 'risky-local-variable t)

(setq-default mode-line-format
              '("%e"
                (:propertize 
                 ("" mode-line-mule-info mode-line-client mode-line-modified mode-line-remote)
                 display
                 (min-width
                  (5.0))   )
                mode-line-frame-identification
                "   "
                mode-line-position
                (vc-mode vc-mode)
                "  " mode-line-modes mode-line-end-spaces ;;  mode-line-misc-info
                ))

;; (defvar-local vv-modeline
;;     '(:eval
;;       (if
;;           (window-dedicated-p)
;;           (propertize "[D]" 'face 'my-modeline-background)
;;         (propertize "[]" 'face 'bold))))

(defvar-local vv-modeline
    '(:eval
      (if
          (buffer-modified-p)
          (if
              (window-dedicated-p)
              (propertize "[D]" 'face 'vv-modif-buff-background) ;;my-modeline-background
            (propertize "[]" 'face 'vv-modif-buff-background))
        ;; ELSE
        (if
              (window-dedicated-p)
              (propertize "[D]" 'face 'my-modeline-background) ;;my-modeline-background
            (propertize "[]" 'face 'bold))
        
        ) ))
    
(put 'vv-modeline 'risky-local-variable t) ;; important !

(defun vv-dedicate ()
  (interactive)
  (message "VV dedicate")
  (if (window-dedicated-p)
      (set-window-dedicated-p (selected-window) nil)
    (set-window-dedicated-p (selected-window) t))
  (message  (format ">>> FENÊTRE DEDIÉE : %s <<<" (window-dedicated-p)))
  (force-mode-line-update) ;; important !

  )

(defface vv-modif-buff-background
  '((t :background "#49b66d" :foreground "black" :inherit bold))
  "Face with a red background for use on the mode line.")
(defface my-modeline-background
  '((t :background "#b2bfe5" :foreground "black" :inherit bold))
  "Face with a red background for use on the mode line.")
(defun my-modeline--buffer-name ()
  "Return `buffer-name' with spaces around it."
  (format " %s " (buffer-name)))
(defvar-local my-modeline-buffer-name
    '(:eval
      (if
          (mode-line-window-selected-p)
          (propertize (my-modeline--buffer-name) 'face 'my-modeline-background)
        (propertize (my-modeline--buffer-name) 'face 'bold)
        )
  ))
(put 'my-modeline-buffer-name 'risky-local-variable t)




;; #################################################################################
;; #######         DIRED-HACKS         #############################################
;; #################################################################################

(put 'dired-find-alternate-file 'disabled nil)
(add-hook 'dired-mode-hook
	  (lambda ()
	    (local-set-key (kbd "<mouse-2>") #'dired-find-alternate-file)))

;; INSTALL 
;; (package-vc-install ;; installe deps "f" et "s" notamment
;;  '(dired-hacks :url "https://github.com/Fuco1/dired-hacks.git")
;;  )
(use-package dired-filter
  :load-path (lambda () (expand-file-name "dired-hacks-0.0.1/dired-hacks-utils.el" elpa-dir)))

;; (use-package dired-hacks
;;   :vc (:url "https://github.com/Fuco1/dired-hacks.git"
;; 	    :rev "v0.0.1"))


;; dired-filter
;; prefix
;; (define-key dired-mode-map (kbd "some-key") dired-filter-map)
;; (("default"
;;   ("PDF"
;;    (extension . "pdf"))
;;   ("LaTeX"
;;    (extension "tex" "bib"))
;;   ("Org"
;;    (extension . "org"))
;;   ("Archives"
;;    (extension "zip" "rar" "gz" "bz2" "tar"))))
(setq dired-filter-group-saved-groups
      '(("default"
         ;; ("Shell" (name . "shell") )
         ("Dired" (mode . dired-mode))
         ;; ("Emacs conf"
         ;;  (and (extension . "el") (directory . "~/.emacs.d/" ) ))
         ("Elisp"
          (extension . "el"))
         ("Scripts"
          (extension "sh" "py"))
         ("BAK"
          (regexp . "SAFE"))
         ("Archives"
          (extension "zip" "rar" "gz" "bz2" "tar"))))
      ) 


;; #################################################################################
;; #######         DEADGREP + WGREP         ########################################
;; #################################################################################

;; INSTALL RIPGREP (apt install + config bashrc)
;; .bashrc
;; export RIPGREP_CONFIG_PATH="$HOME/.ripgreprc"
;; .ripgreprc
;; --glob=!*~
;; --glob=!#*#

;; consult-ripgrep : utilise le fichier .ripgreprc ; pas deadgrep 

(use-package wgrep-deadgrep
  :ensure t)

;; ignore : tester ~ #
;; "o" sur une ligne pour ouvrir dans une autre fenêtre
;; tab sur le nom d'un fichier pour masquer les lignes
;; M-n and M-p 	Move between file headers
;; Change the search directory 
(use-package deadgrep 
  :defer t
  :config
  (setq deadgrep-extra-arguments '("--glob=!*~" "--glob=!#*#"))
  )

(use-package wgrep ;;;;;;;;;;;;;;;; WOOOOOOOOW
  :defer t 
  :bind (("s-e" . wgrep-change-to-wgrep-mode)
	 ) ;; 
  )

;; ###########################################################################################
;; ##############       THÈMES      ##########################################################
;; ###########################################################################################


;; acario light + moonlight
(use-package doom-themes
  :config
  (setq doom-themes-enable-bold t     ; if nil, bold is universally disabled
        doom-themes-enable-italic t)) ; if nil, italics is universally disabled


;; ###########################################################################################
;; ##############       BOOKMARKS       ######################################################
;; ###########################################################################################

;;(load-file (expand-file-name "$HOME/.emacs.d/elpa/bookmarks-menu/bookmarks-menu.el")) ;; https://github.com/ajrosen/bookmarks-menu
(use-package bookmarks-menu)
(bookmarks-menu-add-menu)


;; ###########################################################################################
;; ##############       PLIER-DÉPLIER (CODE FOLD /COLLAPSE BLOCKS)      ######################
;; ###########################################################################################

(use-package savefold                 ;; CONSERVER L'ÉTAT DES PLIAGES ENTRE SESSIONS
  :init
  ;;  list of symbols indicating active backends. Default: '(outline)
  (setq savefold-backends '(outline org hideshow markdown)) ;; enlevé : treesit-fold
  ;; The directory path where the serialization files are stored.
  (setq savefold-directory (locate-user-emacs-file "savefold"))
  ;; When using `savefold' alongside `org-mode', configure the default Org startup
  ;; visibility to ensure that the saved state applies correctly without
  ;; conflicting with internal Org visibility cycles:
  (setq org-startup-folded 'showeverything)
  :config
  (savefold-mode 1))

(use-package kirigami                ;; GESTION UNIFIÉE DES MODES DE PLIAGE https://www.jamescherti.com/emacs-the-definitive-guide-to-code-folding/
  :commands (kirigami-open-fold
             kirigami-open-fold-rec
             kirigami-close-fold
             kirigami-toggle-fold
             kirigami-open-folds
             kirigami-close-folds-except-current
             kirigami-close-folds)
  :bind
  (("C-c z r" . kirigami-open-folds)         ; Open all folds
   ("C-c z a" . kirigami-toggle-fold)))      ; Toggle fold at point   ;; se positionner dans le bloc pour le fermer (pas nécessaire pour ouvrir)

;; nécessaire d'activer `hs-minor-mode' ou autre mode (outline par ex...)
(defun vv-kirigami ()
  ;; todo : détecter extension du fichier ouvert dans le buffer => choisir : si org = outline 
  (interactive)
  (hs-minor-mode)
  (kirigami-mode))
    

;; ###########################################################################################
;; ##########            COMPLÉTION / PREVIEWS           ######################################
;; ###########################################################################################


;; ACTIVER MANUELLEMENT (rustic => conflit possible entre corfu et company)
(defun vv-corfu ()
  "activer manuellement corfu (conflits avec company...)"
    (interactive)
    (message "HELLO :):)")
    (corfu-mode)
    (vertico-mode)
    (vertico-postframe-mode)
    (marginalia-mode))

;;##########   VERTICO    #####################################################################

;; ;; (defun soph/take-me-home ()
;; ;;   (interactive)
;; ;;   (if (looking-back "/" nil)
;; ;;       (progn (call-interactively 'delete-minibuffer-contents) (insert "~/"))
;; ;;     (call-interactively 'self-insert-command)))
;; 
(use-package vertico
  :defer t
  ;; :bind (:map vertico-map ("~" . soph/take-me-home))
  :config
  (vertico-mode)
  (vertico-multiform-mode)
  (setq read-extended-command-predicate       'command-completion-default-include-p
        vertico-cycle                         t
        vertico-count                         100  ; Show more candidates
        read-file-name-completion-ignore-case t   ; Ignore case of file names
        read-buffer-completion-ignore-case    t   ; Ignore case in buffer completion
        completion-ignore-case                t)) ; Ignore case in completion


;; ======= MODIF vertico-postframe.el ==================================
;; 1. créer variable : ajouter
;; (defcustom vertico-posframe-max-width nil ;;  VV
;;   "The max width of vertico-posframe."
;;   :type 'number)
;; 2. ajouter dans vertico-posframe--show, après `(apply #'posframe-show`   
;; :max-width vertico-posframe-max-width ;; VV
;; ======================================================================
(use-package vertico-posframe
  :init
  (setq vertico-posframe-parameters   '((left-fringe  . 6)    ;; Fringes
                                        (right-fringe . 6)
                                        (undecorated  . nil))) ;; Rounded frame
  :config
  (vertico-posframe-mode 1)
  (setq vertico-posframe-border-width 3)
  (setq vertico-posframe-poshandler 'vv-posframe-poshandler-other-corner) ;; VV 
  (setq vertico-posframe-max-width    100      ;; VV : mofif vertico-postframe.el
        vertico-posframe-height       26
        ;; Don't create posframe for these commands
        ;;vertico-multiform-commands    '((consult-line    (:not posframe))
        ;;                                (consult-ripgrep (:not posframe)))
	))

(defun vv-posframe-poshandler-other-corner (info)
  "voir posframe-poshandler-frame-top-left-or-right-other-corner 
  également : posframe-poshandler-point-bottom-left-corner" 

  (let ((window-left (plist-get info :parent-window-left))
        (window-width (plist-get info :parent-window-width))
        (frame-width (plist-get info :parent-frame-width)))
    ;; when equal, put posframe on right because content in window tend to be on left
    (if (<= (+ window-left (/ window-width 2))
            (/ frame-width 2))
        '(-100 . 250)
      '(100 . 250))))
    

(defun stop-using-minibuffer ()
  "kill the minibuffer"
  (when (and (>= (recursion-depth) 1) (active-minibuffer-window))
    (abort-recursive-edit)))
(add-hook 'mouse-leave-buffer-hook 'stop-using-minibuffer)


; ------------------ CORFU -------------------------------------------------

;; (global-company-mode 0) ;; todo : essayer d'enlever et vérifier que corfu marche

(setq tab-always-indent 'complete) ;; 

(use-package corfu
  :hook (after-init . global-corfu-mode)
  :custom
  (corfu-count         5)
  (corfu-auto          t)
  
  (corfu-auto-delay    0.3)
  (corfu-separator     ?*)         ;; Use space as separator
  ;(corfu-quit-at-boundary 'separator) ;; Quit at boundary unless separator inserted
  ;(corfu-quit-no-match 'separator) 

  (corfu-auto-prefix   3)  
  (corfu-cycle t) ; cycle around to first entry after reaching the last
  (corfu-preview-current nil) ; don't expand text at point until I press return
  (corfu-min-width 20)
  (corfu-on-exact-match 'insert) ; complete if there is only a single candidate
  (corfu-quit-no-match t)
  (corfu-quit-at-boundary t)
  :config
  ;(setq corfu-popupinfo-delay '(1.25 . 0.5))
  (corfu-popupinfo-mode 1) ; shows documentation next to completions

  ;; sort by input history
  (with-eval-after-load 'savehist
    (corfu-history-mode 1)
    (add-to-list 'savehist-additional-variables 'corfu-history))
  )

(use-package cape
  :defer 1
  :config
  (add-hook 'completion-at-point-functions #'cape-dabbrev 200)       ;; Complete word from current buffers. See also dabbrev-capf.
  (add-hook 'completion-at-point-functions #'cape-file 20)           ;; Complete file name.
  (add-hook 'completion-at-point-functions #'cape-elisp-symbol 200)  ;; Complete Elisp symbol
  (add-hook 'completion-at-point-functions #'cape-history 20)        ;; Complete from Eshell, Comint or minibuffer history
  (add-hook 'completion-at-point-functions #'cape-keyword 20)        ;; Complete programming language keyword.
  )

(use-package capf-autosuggest)
;;(add-hook 'comint-mode-hook #'capf-autosuggest-mode)
;;(add-hook 'eshell-mode-hook #'capf-autosuggest-mode)

; ------------------ ORDERLESS -----------------------------------------

(use-package orderless
  :ensure t
  :config
  (setq completion-styles '(orderless basic partial-completion)
        completion-category-overrides '((file (styles basic partial-completion)))))

;; ------------------ CONSULT + MARGINALIA ----------------------------------------------

(use-package consult
  ;:config
  ;(setq consult-find-args "find  /home/rootlub/.emacs.d -not ( -path */.[A-Za-z]* -prune )")  
  :bind
  (:map isearch-mode-map
        ("C-l" . vv-isearch-consult-line-from-isearch))
  :config
  (consult-customize
   consult-theme :preview-key '(:debounce 0.2 any)
   ;; consult-ripgrep consult-git-grep consult-grep consult-man
   ;; consult-bookmark consult-recent-file consult-xref
   ;; consult-source-bookmark consult-source-file-register
   ;; consult-source-recent-file consult-source-project-recent-file 
   consult-line :preview-key "s-,"
  )
  )

(setq consult-find-args "find  /home/rootlub/.emacs.d -not ( -path */.[A-Za-z]* -prune )") ;; marche pas : la variable doit être customizée à la main...

(global-set-key (kbd "C-f") 'consult-line) ;; https://blog.chmouel.com/posts/emacs-isearch/
(defun vv-isearch-consult-line-from-isearch ()
    "Invoke `consult-line' from isearch."
    (interactive)
    (let ((query (if isearch-regexp
               isearch-string
             (regexp-quote isearch-string))))
      (isearch-update-ring isearch-string isearch-regexp)
      (let (search-nonincremental-instead)
        (ignore-errors (isearch-done t t)))
      (consult-line query)))
(use-package consult
  :bind
  (:map isearch-mode-map
        ("C-l" . vv-isearch-consult-line-from-isearch))
   )

(use-package marginalia
  :ensure t
  :init 
  (marginalia-mode 1))


;; #################################################################################
;; #######         VV-CONSULT-SHELL         ########################################
;; #################################################################################


(defun vv-consult-shell (cmd initial-str post-process)
  "ouvre un buffer temporaire : RET pour quitter vertico et tuer le buffer"
  (interactive)
  (message "VV fc° : vv-consult-shell")
  (message cmd)
  (with-temp-buffer-window "*vv-shell*" nil 
    (switch-to-buffer "*vv-shell*")        
    (insert (shell-command-to-string cmd)) ;; (call-process-shell-command  cmd nil "*vv-shell*") ;; insère directement dans le buffer
    (funcall post-process) ;; funcall = référence à une fonction passée en argument   
    (setq consult-preview-key "s-,") ;; la config globale de consult est ignorée : on doit éviter la preview d'autres buffers
    (consult-line initial-str 0)
    (kill-buffer "*vv-shell*")))

(defun vv-repl (rg1 rg2)
  (beginning-of-buffer)
  (message rg1)
  (while (re-search-forward rg1 nil t)
    (replace-match rg2)))

(defun vv-process-output-raccourcis ()
  (let ((rg1 "^/home.+?\\.elunset-key.+kbd.+")
        (rg2 ""))
    (vv-repl rg1 rg2))
  (let ((rg1 ".+unset-key.+kbd.+")
        (rg2 ""))
    (vv-repl rg1 rg2))
  (let ((rg1 ".+kbd +\"\\(.+?\\)\") +'\\(.+?\\))")
        (rg2 "\\1  =>  \\2"))
    (vv-repl rg1 rg2))
  )
  
(defun vv-grep-raccourcis ()
  "cherche tous les raccourcis définis manuellement dans pre-early-init et post-init"  
  (interactive)
  (let ((cmd-grep "grep 'kbd' ~/.emacs.d/*.el --include=pre-early-init.el --include=post-init.el"))
    (vv-consult-shell cmd-grep "" #'vv-process-output-raccourcis))) ;; la chaîne vide = initial-str = chaîne recherchée


(global-set-key (kbd "s-<") 'vv-grep-raccourcis)



;; ###########################################################################################
;; ##########            ORG-MODE           ##################################################
;; ###########################################################################################

(use-package org
	:defer t
	:config
	(org-babel-do-load-languages
	 'org-babel-load-languages
	 '((shell . t)))
	(setq org-hide-emphasis-markers t)
	(dolist (face '((org-level-1 . 1.35)
		(org-level-2 . 1.25)
		(org-level-3 . 1.15)
		(org-level-4 . 1.00)
		(org-level-5 . 1.00)
		(org-level-6 . 1.00)
		(org-level-7 . 1.00)
		(org-level-8 . 1.00)))
	(set-face-attribute 
		(car face) nil
		:weight 'regular  
		;; :box `(:line-width 4 :color , "gray20") ;; espacer les headlines 
		:height
		(cdr face)))) ;;
	(require 'org-indent)
	;;(set-face-attribute 'org-indent nil :inherit '(org-hide fixed-pitch))
	(set-face-attribute 'org-block nil	:background "gray94"	:foreground nil :inherit 'fixed-pitch :height 0.9)
	(set-face-attribute 'org-code nil		:inherit '(shadow fixed-pitch) :height 0.85)
	(set-face-attribute 'org-indent nil		:inherit '(org-hide fixed-pitch) :height 0.85)
	(set-face-attribute 'org-verbatim nil		:inherit '(shadow fixed-pitch) :height 0.85)
	(set-face-attribute 'org-special-keyword nil		:inherit '(font-lock-comment-face
	fixed-pitch))
	(set-face-attribute 'org-meta-line nil :inherit '(font-lock-comment-face fixed-pitch))
	(set-face-attribute 'org-checkbox nil		 :inherit 'fixed-pitch)

(add-to-list 'org-emphasis-alist                                 ;; highlight
             '("*" (:background "#e0f7c8" :foreground "black")
               ))

(add-hook 'org-mode-hook 'variable-pitch-mode)

(defun vv/org-mode-keys ()
  ""
  (define-key org-mode-map (kbd "M-h") 'query-replace))

(add-hook 'org-mode-hook #'vv/org-mode-keys)
(add-hook 'org-mode-hook #'turn-on-visual-line-mode)


;; -------------------- ORG APPEAR ----------------------------------------

;; (load-file (expand-file-name "$HOME/.emacs.d/elpa/org-appear/org-appear.el")) 
(use-package org-appear
  :load-path (lambda () (expand-file-name "org-appear/org-appear.el" elpa-dir))
	;; :ensure t                          ;;    <-- permet d'installer si absent mais semble bloquer le lancement...
	:commands (org-appear-mode)
	:hook     (org-mode . org-appear-mode)
	:config
	(setq org-hide-emphasis-markers t)  ; Must be activated for org-appear to work
	(setq org-appear-autoemphasis   t   ; Show bold, italics, verbatim, etc.
		org-appear-autolinks      t   ; Show links
		org-appear-autosubmarkers t)) ; Show sub- and superscripts


;; --------------------  ORG SUPERSTAR  ---------------------------------------------

;; INSTALL :  cd ~/.emacs.d/elpa/ && git clone https://github.com/integral-dw/org-superstar-mode.git && mv org-superstar-mode/ org-superstar
(use-package org-superstar
	:load-path (lambda () (expand-file-name "org-superstar/org-superstar.el" elpa-dir))
	:config
	(setq org-superstar-leading-bullet " ")
    ;; "▷" "○" "◉" "▶" "◈" "▣"
	(setq org-superstar-headline-bullets-list '("◆" "▶" "◉"  "⚬" "◼"  "⇨"  "--"))
	(setq org-superstar-special-todo-items t) ;; Makes TODO header bullets into boxes
	(setq org-superstar-todo-bullet-alist '(("TODO"	. 9744)
		("WAIT"	. 9744)
		("READ"	. 9744)
		("PROG"	. 9744)
		("DONE"	. 9745)))
	:hook (org-mode . org-superstar-mode))

;; -------------------- ORG IMAGES -------------------------------------------


;; ajout d'images
;; (with-eval-after-load 'org  
;; 	(define-key org-mode-map (kbd "s-i") 'org-display-inline-images))  


;; ###########################################################################################
;; ##########            ORG-REMARK           ################################################
;; ###########################################################################################

(use-package org-remark
  :ensure t
  :config
  (setq org-remark-notes-file-name #'vv-set-remark-path)
  (setq org-remark-icon-notes "  📌")
  ;; ;; (side . right) ;; (slot . 1) `display-buffer-use-some-window' display-buffer-in-atom-window
  (setq org-remark-notes-display-buffer-action
   '(  
     (vv-display-buffer-right-panel)
     )))

(org-remark-global-tracking-mode +1) ;; Without this global minor mode, you would need to remember to activate org-remark-mode for each file where you add highlights and annotation. This is often unpractical. 

;; REGROUPER DANS UN SEUL DOSSIER ; chaque fichier porte le nom du fichier initial 
(defun vv-set-remark-path ()
  (concat "~/.emacs.d/marginalia/" 
          (file-name-base (org-remark-notes-file-name-function))
          ".org"))
(defun vv-display-buffer-right-panel (buf lst)  ; ORG-REMARK 
  "l = alist / display-buffer-alist ; non utilisé ici mais nécessaire"
  ;;Pour tester, remplacer buf par `(get-buffer "*scratch*")
  (let ((wnd (windmove-find-other-window 'right)))
    (if (window-dedicated-p wnd)
        (progn 
          (split-window-right (floor (* 0.7 (window-width))))
          (set-window-buffer 
           (windmove-find-other-window 'right) buf)) 
      (progn 
        (set-window-buffer wnd buf)))))



(define-advice display-buffer
    (:around (orig-fn &rest args) tracing-fn)
  (message "displa-buffer called with args %S" orig-fn args)
  (let ((res (apply orig-fn args)))
    (message "display-buffer returned %S" res)
    res))


;; ###########################################################################################
;; ##########            MARKDOWN           ##################################################
;; ###########################################################################################

;; --------- MARKDOWN (à activer manuellement la première fois : M-x markdown-mode

;; installé manuellement : markdown-indent-mode https://github.com/whhone/markdown-indent-mode

;; (require 'package)
;; (add-to-list 'package-archives
;;              '("melpa-stable" . "https://stable.melpa.org/packages/"))
;; (package-initialize) ;; produit un warning...

(use-package markdown-mode
  :ensure t
  :mode ("README\\.md\\'" . gfm-mode)
  :init (setq markdown-command "multimarkdown")
  :bind (:map markdown-mode-map
              ("C-c C-e" . markdown-do)))

(defun vv/markdown-heading-keys ()
  "Set M-left/M-right to promote/demote headings in Markdown buffers."
  (define-key markdown-mode-map (kbd "M-<up>")  'markdown-move-up)
  (define-key markdown-mode-map (kbd "M-<down>")  'markdown-move-down)
  (define-key markdown-mode-map (kbd "M-<left>")  'markdown-promote)
  (define-key markdown-mode-map (kbd "M-<right>") 'markdown-demote))

(add-hook 'markdown-mode-hook #'turn-on-visual-line-mode)    ;; par défaut on veut le word wrapping visual-line pour les fichiers 
(add-hook 'markdown-mode-hook #'vv/markdown-heading-keys)

;;----------    MARKDOWN : MISE EN FORME   ---------------------------------

(use-package markdown-indent-mode                      ;; À INSTALLER
  :hook (markdown-mode . markdown-indent-mode))


;; ###########################################################################################
;; ##########            DEVELOPPEMENT           #############################################
;; ###########################################################################################

;; ---------------- LSP / +UI ------------------------------------ 

;; (use-package lsp-mode
;;   :defer t
;;   :config
;;   (setq lsp-diagnostics-provider :flycheck
;;         lsp-completion-provider  :none)       ;; I use corfu
;;   ;; Disable visual features
;;   (setq ;;lsp-headerline-breadcrumb-enable nil  ;; No breadcrumbs
;;         ;;lsp-lens-enable                  nil  ;; No lenses
;;         ;;lsp-enable-symbol-highlighting   nil  ;; Don't highlight current symbol
;; 
;;         lsp-file-watch-threshold         2000
;;         lsp-format-buffer-on-save        nil
;; 
;;         ;; Limit raising of the echo area to show docs
;;         lsp-signature-doc-lines          3)
;; 
;;   (with-eval-after-load 'lsp-modeline
;;     (set-face-attribute 'lsp-modeline-code-actions-preferred-face nil
;;                         :inherit 'font-lock-comment-face)
;;     (set-face-attribute 'lsp-modeline-code-actions-face nil
;;                         :inherit 'font-lock-comment-face))
;;   )
;; 
;; (use-package lsp-ui
;;   :after lsp-mode
;;   :config
;;   (setq lsp-ui-sideline-enable nil
;;         lsp-ui-doc-enable      nil))


;; ------------------  RUSTIC  --------------------------------------------

;; 
;; (use-package rustic
;;   :ensure t
;;   ;; :hook (kirigami-mode) ;; marche pas...
;;   :config
;;   (setq rustic-format-on-save nil)
;;   :custom
;;   (rustic-cargo-use-last-stored-arguments t))
;; 
;; 
;; (add-hook 'rustic-mode-hook 'kirigami-mode)
;; (add-hook 'rustic-mode-hook 'hs-minor-mode)
;; ;; (add-hook 'rustic-mode-hook 'annotate-mode) ;; marche
;; (add-hook 'rustic-mode-hook 'org-remark-mode)
;; ;;(add-hook 'rustic-mode-hook 'lsp-ui-imenu) marche pas...


;; ###########################################################################################
;; ##########            OBSOLETE OU NON TERMINÉ           ###################################
;; ###########################################################################################

;; ------------- VISUAL REGEXP -------------------------

;; visual-regexp-steroids utilise 1 script python 
;; ~/.emacs.d/elpa/visual-regexp-steroids-20170222.253/regexp.py
;; la commande par défaut est "python <script.py>" => remplacer par "python3"
;; nom de la variable commande : vr/command-python
;; M-x h + v (aide interactive sur la variable permet de la modifier)
;; Doc : https://github.com/benma/visual-regexp-steroids.el

;; C-c i: toggle case,
;; C-c m: toggle multiline match of ^ and $,
;; C-c s: toggle dot matches newline

;; (require 'visual-regexp-steroids)
;; (define-key global-map (kbd "C-c r") 'vr/replace)
;; (define-key global-map (kbd "C-c q") 'vr/query-replace)
;; ;; if you use multiple-cursors, this is for you:
;; (define-key global-map (kbd "C-c m") 'vr/mc-mark)
;; ;; to use visual-regexp-steroids's isearch instead of the built-in regexp isearch, also include the following lines:
;; (define-key esc-map (kbd "C-r") 'vr/isearch-backward) ;; C-M-r
;; (define-key esc-map (kbd "C-s") 'vr/isearch-forward) ;; C-M-s

;; (require 'visual-regexp)
;; (define-key global-map (kbd "C-c r") 'vr/replace)
;; (define-key global-map (kbd "C-c q") 'vr/query-replace)
;; ;; if you use multiple-cursors, this is for you:
;; (define-key global-map (kbd "C-c m") 'vr/mc-mark)



;; ###########################################################################################
;; ##########            HISTORIQUE ETC (suite conf minimal-emacs)           #################
;; ###########################################################################################


;; Auto-revert in Emacs is a feature that automatically updates the
;; contents of a buffer to reflect changes made to the underlying file
;; on disk.
(use-package autorevert
  :ensure nil
  :commands (auto-revert-mode global-auto-revert-mode)
  :hook
  (after-init . global-auto-revert-mode)
  :custom
  (auto-revert-interval 3)
  (auto-revert-remote-files nil)
  (auto-revert-use-notify t)
  (auto-revert-avoid-polling nil)
  (auto-revert-verbose t))

;; Recentf is an Emacs package that maintains a list of recently
;; accessed files, making it easier to reopen files you have worked on
;; recently.
(use-package recentf
  :ensure nil
  :commands (recentf-mode recentf-cleanup)
  :hook
  (after-init . recentf-mode)

  :custom
  (recentf-auto-cleanup (if (daemonp) 300 'never))
  (recentf-exclude
   (list "\\.tar$" "\\.tbz2$" "\\.tbz$" "\\.tgz$" "\\.bz2$"
         "\\.bz$" "\\.gz$" "\\.gzip$" "\\.xz$" "\\.zip$"
         "\\.7z$" "\\.rar$"
         "COMMIT_EDITMSG\\'"
         "\\.\\(?:gz\\|gif\\|svg\\|png\\|jpe?g\\|bmp\\|xpm\\)$"
         "-autoloads\\.el$" "autoload\\.el$"))

  :config
  ;; A cleanup depth of -90 ensures that `recentf-cleanup' runs before
  ;; `recentf-save-list', allowing stale entries to be removed before the list
  ;; is saved by `recentf-save-list', which is automatically added to
  ;; `kill-emacs-hook' by `recentf-mode'.
  (add-hook 'kill-emacs-hook #'recentf-cleanup -90))

;; savehist is an Emacs feature that preserves the minibuffer history between
;; sessions. It saves the history of inputs in the minibuffer, such as commands,
;; search strings, and other prompts, to a file. This allows users to retain
;; their minibuffer history across Emacs restarts.
(use-package savehist
  :ensure nil
  :commands (savehist-mode savehist-save)
  :hook
  (after-init . savehist-mode)
  :custom
  (savehist-autosave-interval 600)
  (savehist-additional-variables
   '(kill-ring                        ; clipboard
     register-alist                   ; macros
     mark-ring global-mark-ring       ; marks
     search-ring regexp-search-ring)))

;; save-place-mode enables Emacs to remember the last location within a file
;; upon reopening. This feature is particularly beneficial for resuming work at
;; the precise point where you previously left off.
(use-package saveplace
  :ensure nil
  :commands (save-place-mode save-place-local-mode)
  :hook
  (after-init . save-place-mode)
  :custom
  (save-place-limit 400))
  
;; Enable `auto-save-mode' to prevent data loss. Use `recover-file' or
;; `recover-session' to restore unsaved changes.
(setq auto-save-default t)

(setq auto-save-interval 300)
(setq auto-save-timeout 30)



;; ###########################################################################################
;; ##########            AGENT-SHELL (PiG via ACP)                                         ##
;; ###########################################################################################

;; agent-shell + deps: installed from source (MELPA tarball for acp was broken)
;; Cloned: acp/, shell-maker/, agent-shell/ in ~/.emacs.d/
(dolist (dir '("acp" "shell-maker" "agent-shell"))
  (add-to-list 'load-path (expand-file-name dir user-emacs-directory)))

(use-package agent-shell
  :ensure nil
  :config
  (setq agent-shell-pi-acp-command
        '("/home/clawd/.local/bin/pig-acp" "--pig" "/home/clawd/.local/bin/pig"))
  (setq agent-shell-pi-environment
        '("HOME=/home/clawd"
          "PIG_HOME=/home/clawd/.pig"
          "XDG_CONFIG_HOME=/home/clawd/.config"
          "PI_PROVIDER=llama.cpp"
          "PI_MODEL=unsloth/Qwen4-35B-A3B-GGUF:Q4_K_M"
          ;; Documented "login without /login" mechanism: pig reads these even
          ;; when auth.json is missing/reset, so the llama.cpp connection is
          ;; always available (see vv-pig-login for the auth.json side).
          "LLAMA_BASE_URL=http://192.168.122.1:8001"
          "LLAMA_API_KEY=llama"
          "PATH=/home/clawd/.config/nvm/versions/node/v26.15.1/bin:/home/clawd/.local/bin:/usr/local/bin:/usr/bin:/bin"))
  ;; Set default model so pig-acp sends session/set_model before first prompt
  (defun agent-shell-pi-make-agent-config ()
    "Create a Pi coding agent configuration with default model."
    (agent-shell-make-agent-config
     :identifier 'pi
     :mode-line-name "Pi"
     :buffer-name "Pi"
     :shell-prompt "Pi> "
     :shell-prompt-regexp "Pi> "
     :icon-name "pi.png"
     :welcome-function #'agent-shell-pi--welcome-message
     :client-maker (lambda (buffer)
                     (agent-shell-pi-make-client :buffer buffer))
     :notification-adapter #'agent-shell-pi--notification-adapter
     :default-model-id (lambda () "llama.cpp/unsloth/Qwen4-35B-A3B-GGUF:Q4_K_M")
     :install-instructions "See https://github.com/badlogic/pi-mono/tree/main/packages/coding-agent for Pi installation."))
  ;; Full history on session resume
  (setq agent-shell-session-restore-verbosity 'full)
  ;; Performance: coalesce streamed chunks more aggressively (default 0.05s)
  ;; Helps on slow hardware by reducing render frequency during streaming
  (setq agent-shell--stream-render-interval 0.2)

  ;; Bug fix (DEFINITIVE): an empty source list is the ONLY setting that
  ;; guarantees nothing is ever auto-inserted into the agent buffer.  The
  ;; DWIM context feature (agent-shell--dwim -> agent-shell--context) used
  ;; to grab the active region / current line and insert it as a <context>
  ;; block whenever agent-shell-pi-start-agent ran.  With 'nil' here, no
  ;; context is ever collected.  To send something deliberately, use
  ;; agent-shell-send-region (C-u M-x agent-shell-send-region) or @ files.
  (setq agent-shell-context-sources nil)

  ;; Run the code block at point in an external terminal (org-mode C-c C-c equivalent)
  (defun vv/run-code-block-external ()
    "Run the rendered code block at point in an external qterminal."
    (interactive)
    (if-let* ((body (agent-shell-markdown-source-block-at-point)))
        (start-process "code-block" nil "qterminal" "-e" "bash" "-c"
                       (concat body "\nexec bash"))
      (user-error "No code block at point")))

  ;; agent-shell is loaded eagerly here, so bind directly
  (define-key agent-shell-mode-map (kbd "C-c C-r") #'vv/run-code-block-external)

  ;; RET inserts a newline instead of submitting (avoids sending
  ;; incomplete prompts by mistake); submit with C-RET or S-RET.
  (define-key agent-shell-mode-map (kbd "RET") #'newline)
  (define-key agent-shell-mode-map (kbd "<S-return>") #'agent-shell-submit))

(message ">>>  post-init LOADED  <<<")

;;--------- VV START SCREEN (PiGo) ---------------------------------------
;; Button-only dashboard. Shown at startup by `vv-charge-persp' (last step)
;; (set in pre-early-init.el) so it replaces *scratch* in the main window.

(defvar vv-pigo-dir "/home/clawd/PiGo/"
  "PiGo project root, used by the start screen links.")

(defun vv-start-screen--button (label action &optional indent)
  "Insert a clickable LABEL button running ACTION, on its own line.
INDENT is plain text inserted BEFORE the button (so the underline
starts at the text, not at the margin)."
  (insert (or indent ""))
  (insert-button label
                 'action (lambda (_) (funcall action))
                 'help-echo "mouse-1: activate"
                 'face '(:foreground "steelblue" :underline t))
  (insert "\n"))

(defun vv-pigo-dired ()
  "Set default directory to PiGo and open dired there.  Bound to C-p i."
  (interactive)
  (setq default-directory vv-pigo-dir)
  (dired vv-pigo-dir))

(defun vv-pigo-start-buffer ()
  "Create or refresh the *PiGo Start* dashboard; return the buffer."
  (let ((buf (get-buffer-create "*PiGo Start*")))
    (with-current-buffer buf
      (let ((inhibit-read-only t))
        (erase-buffer)
        (insert " # PiGo -- agent workspace\n\n")
        (if (string= default-directory vv-pigo-dir)
            (progn
              (insert "  Working directory: PiGo (OK)\n")
              (insert "  Model: C-p L (vv-llama-load): choose in llama router\n")
              (insert "         -- takes a few seconds\n")
              (vv-start-screen--button
               " Docs: doc-Pi-Go/HELP-PIG.md  (llama.cpp config)"
               (lambda () (interactive)
                 (find-file (concat vv-pigo-dir "doc-Pi-Go/HELP-PIG.md")))
               "         ")
              (insert "  Web search (pi-vvsearxng extension)\n")
              (vv-start-screen--button
               "Docs: doc-Pi-Go/RAPPORT-PI-SEARXNG.md"
               (lambda () (interactive)
                 (find-file (concat vv-pigo-dir "doc-Pi-Go/RAPPORT-PI-SEARXNG.md")))
               "         ")
              (insert "\n"))
          (insert "  Working directory is NOT PiGo:\n")
          (vv-start-screen--button
           "click here to set directory + dired (vv-pigo-dired, C-p i)"
           #'vv-pigo-dired
           "  ")
          (insert "\n"))
        (vv-start-screen--button
         "Open PiGo folder    dired  /home/clawd/PiGo/"
         #'vv-pigo-dired
         "  ")
        (vv-start-screen--button
         "Git snapshot        DEV/sync-vm-users/git-autosync.sh"
         (lambda () (interactive)
           (compile (concat "bash " vv-pigo-dir
                            "DEV/sync-vm-users/git-autosync.sh")))
         "  ")
        (insert "\n # Key bindings (agent-shell buffers):\n")
        (dolist (kb '(("RET"     "newline"                    "insert newline in prompt")
                      ("S-RET"   "agent-shell-submit"         "submit prompt")
                      ("C-c C-c" "agent-shell-interrupt"      "interrupt agent")
                      ("C-c C-r" "vv/run-code-block-external" "run code block (qterminal)")
                      ("TAB / n" "agent-shell-next-item"      "next item")
                      ("TAB / p" "agent-shell-previous-item"  "previous item")
                      ("C-p g"   "vv-git-save"                "git commit+push all (global)")
                      ("C-p m"   "vv/set-session-model"       "switch agent model (global)")
                      ("C-p L"   "vv-llama-load"              "load model into router (global)")
                      ("C-p u"   "vv-llama-unload"            "unload model from router (global)")
                      ("C-p t"   "vv-open-transcript"         "open full session transcript (global)")))
          (insert (format "  %-8s %-30s %s\n" (nth 0 kb) (nth 1 kb) (nth 2 kb))))
        (insert "\n # Documentation:\n")
        (dolist (doc '(("README (tutorial)"  . "DEV/VM-PiGo-release/README.md")
                       ("doc-Pi-Go README"   . "doc-Pi-Go/README.md")
                       ("NOTE pig-emacs"     . "doc-Pi-Go/NOTE-pig-emacs.md")
                       ("NOTE system prompt" . "doc-Pi-Go/NOTE-system-prompt.md")                      
                       ("AGENTS.md (agent)"  . "/home/clawd/.pig/agent/AGENTS.md")))
          (let ((path (if (file-name-absolute-p (cdr doc))
                          (cdr doc)
                        (expand-file-name (cdr doc) vv-pigo-dir))))
            (vv-start-screen--button
             (format "%-20s %s" (car doc) path)
             (lambda () (interactive) (find-file path))
             "  ")))
        (goto-char (point-min))))
    buf))

(defun vv-start-screen ()
  "Display *PiGo Start* in the biggest window and focus it.
Focus-safe: if the buffer already has a window, that window is just
selected -- `switch-to-buffer' is NEVER used on an arbitrary window
(it re-displays the buffer there, clobbering e.g. the ibuffer sidebar).
No retry timer: startup is sequential now."
  (interactive)
  (let ((buf (vv-pigo-start-buffer)))
    (let ((w (get-buffer-window buf)))
      (if w
          (select-window w)
        (let ((main (vv--biggest-window)))
          (when main (select-window main))
          (switch-to-buffer buf))))
    ;; Kill the scratch buffer so the start screen truly replaces it
    (when-let* ((scratch (get-buffer "*scratch*")))
      (kill-buffer scratch))))

;; The start screen is displayed by `vv-charge-persp' (after-init-hook),
;; as the LAST step of the sequential startup: perspective buffers ->
;; collapse windows -> ibuffer sidebar -> start screen.  No extra hook,
;; no `initial-buffer-choice', no retry timer -- `command-line-1' then
;; finds `initial-buffer-choice' nil and touches no window at all.
(setq default-directory "/home/clawd/PiGo/")

;;--------- VV AGENT-SHELL COMPLETION FIX ---------------------------------
;; cape-history completes from comint history (= past prompts) in
;; agent-shell buffers -> flood of long candidates.  Use a buffer-local
;; capf list: file + dabbrev only.  agent-shell's own @/ completions
;; call their capfs directly, unaffected.

(with-eval-after-load 'agent-shell
  (defun vv-agent-shell-capf ()
    (setq-local completion-at-point-functions
                (list #'cape-file #'cape-dabbrev)))
  (add-hook 'agent-shell-mode-hook #'vv-agent-shell-capf))

;;--------- VV GIT SAVE (one-key commit of everything) -----------------------
;; Wraps DEV/sync-vm-users/git-autosync.sh -- the single source of truth:
;; stages, commits and pushes BOTH /home/clawd/PiGo and ~/.emacs.d, plus
;; the gitea mirror when present.  One shortcut: C-p g.  Prompts for a
;; commit message with an auto-generated default (RET accepts it).

(defun vv-git-save (message)
  "Add, commit and push ALL modifications (PiGo + .emacs.d + gitea).
MESSAGE is the commit message; RET accepts the auto-generated default.
Runs `git-autosync.sh', the same script used from the shell, so the
behaviour is identical whichever side you commit from."
  (interactive
   (list (read-string "Git commit message: "
                      (format "auto: %s"
                              (format-time-string "%Y-%m-%d %H:%M")))))
  (let ((script "/home/clawd/PiGo/DEV/sync-vm-users/git-autosync.sh")
        (out (get-buffer-create " *git-save*")))
    (unless (file-executable-p script)
      (user-error "Git autosync script not found: %s" script))
    (with-current-buffer out (erase-buffer))
    (let ((code (call-process "bash" nil out nil script message))
          (text (with-current-buffer out
                  (string-trim (buffer-string)))))
      (if (= code 0)
          (message "Git save: %s" (if (string-empty-p text) "done" text))
        (display-buffer out)
        (user-error "Git save failed (exit %d) -- see *git-save*" code)))))

;;--------- VV MODEL SWITCH (agent-shell, from anywhere) ---------------------
;; Canonical switcher: `agent-shell-set-session-model' (C-c C-v inside a chat
;; buffer).  Its model list comes from pig via ACP (session/new
;; availableModels -- the llama.cpp router's discovered models when pig
;; points at it).  It errors outside an agent-shell buffer, hence this
;; wrapper + an autoload so M-x always finds it.

(autoload #'agent-shell-set-session-model "agent-shell" nil t)

(defun vv/set-session-model ()
  "Switch the model of an agent-shell session, from anywhere.
Uses the current buffer when it is an agent-shell buffer, else the most
recent one.  Selection sends ACP session/set_model to pig; with a
llama.cpp router the first prompt then waits for that model to load."
  (interactive)
  (let ((buf (if (derived-mode-p 'agent-shell-mode)
                 (current-buffer)
               (seq-find (lambda (b)
                           (with-current-buffer b
                             (derived-mode-p 'agent-shell-mode)))
                         (buffer-list)))))
    (unless (and buf (buffer-live-p buf))
      (user-error "No agent-shell session -- start one first (M-x agent-shell-pi-start-agent)"))
    (with-current-buffer buf
      (agent-shell-set-session-model))))

;;--------- VV PIG LOGIN (persistent llama.cpp provider) ---------------------
;; /login in the pig TUI writes ~/.pig/agent/auth.json -- that IS the
;; persistent login.  The same values are also passed to pig through
;; agent-shell-pi-environment, so the connection survives even if auth.json
;; is reset.  vv-pig-login is a one-keystroke repair tool (no TUI needed).

(defun vv-pig-login (&optional url)
  "Ensure pig's llama.cpp provider is configured (persistent login).
Writes/repairs the llama.cpp provider entry in ~/.pig/agent/auth.json with
URL (default `vv-llama-url').  Other providers in the file are preserved.
Refuses to overwrite an unparseable file rather than destroy it."
  (interactive)
  (let* ((url (or url vv-llama-url))
         (auth-file (expand-file-name ".pig/agent/auth.json" "~"))
         (root (if (file-exists-p auth-file)
                   (ignore-errors
                     (json-parse-string
                      (with-temp-buffer
                        (insert-file-contents auth-file)
                        (buffer-string))
                      :object-type 'hash-table))
                 (make-hash-table :test 'equal))))
    (unless (hash-table-p root)
      (user-error "Cannot parse %s -- fix or delete it, then run vv-pig-login again"
                  auth-file))
    (let ((env (make-hash-table :test 'equal))
          (entry (make-hash-table :test 'equal)))
      (puthash "LLAMA_BASE_URL" url env)
      (puthash "type" "api_key" entry)
      (puthash "key" "llama" entry)
      (puthash "env" env entry)
      (puthash "llama.cpp" entry root)
      (make-directory (file-name-directory auth-file) t)
      (with-temp-file auth-file
        (insert (json-serialize root))))
    (message "pig login OK: llama.cpp -> %s  (%s)" url auth-file)))

;;--------- VV LLAMA ROUTER (direct HTTP, no pig involved) -------------------
;; llama.cpp router mode: the server discovers GGUF models and loads/unloads
;; them on demand.  Plain OpenAI-compatible API (/v1/...) plus the router
;; endpoints POST /models/load and POST /models/unload (build b13607+).
;; Chat streams via curl -sN + an SSE filter (non-blocking).

(require 'json)      ; json-serialize / json-parse-string (not preloaded)
(require 'subr-x)    ; when-let* (not preloaded)
(require 'map)       ; map-nested-elt (built-in emacs-lisp/map, not preloaded)

(defgroup vv-llama nil
  "Direct interface to the llama.cpp server (router mode)."
  :group 'convenience)

(defcustom vv-llama-url "http://192.168.122.1:8001"
  "Base URL of the llama.cpp server (OpenAI-compatible API)."
  :type 'string
  :group 'vv-llama)

(defcustom vv-llama-default-model
  "unsloth/Qwen4-35B-A3B-GGUF:Q4_K_M"
  "Model id offered first and used when the server list is unreachable."
  :type 'string
  :group 'vv-llama)

(defvar vv-llama--model-history nil
  "History for `vv-llama--read-model'.")

(defvar vv-llama--sse-carry ""
  "Incomplete SSE data carried between filter calls (buffer-local).")

(defun vv-llama--fetch-models ()
  "Return model ids from GET /v1/models; nil when the server is down."
  (with-temp-buffer
    (when (= 0 (call-process "curl" nil t nil "--max-time" "5" "-s"
                             (concat vv-llama-url "/v1/models")))
      (let ((obj (ignore-errors
                   (json-parse-string (buffer-string)
                                      :object-type 'plist
                                      :array-type 'list))))
        (mapcar (lambda (m) (plist-get m :id)) (plist-get obj :data))))))

(defun vv-llama--read-model ()
  "Completing-read a model id: server list, default, or free input."
  (completing-read
   "Llama model: "
   (delete-dups (append (vv-llama--fetch-models)
                        (list vv-llama-default-model)))
   nil nil nil 'vv-llama--model-history vv-llama-default-model))

(defun vv-llama--json (alist)
  "Serialize ALIST (pairs of string key and value) to a JSON object string.
`json-serialize' maps hash-tables to JSON objects and vectors to arrays;
plain lists and plists are NOT accepted as objects, hence this helper.
A list value is turned into a vector (i.e. a JSON array)."
  (let ((h (make-hash-table :test 'equal)))
    (dolist (pair alist)
      (let ((k (car pair))
            (v (cdr pair)))
        (puthash k (if (listp v) (apply #'vector v) v) h)))
    (json-serialize h)))

(defun vv-llama--router-post (action model)
  "POST /models/ACTION for MODEL asynchronously (long loads don't block).
Reports the outcome in the minibuffer; raw output in *llama-router*."
  (let* ((buf (get-buffer-create " *llama-router*"))
         (proc (start-process (concat "llama-" action) buf "curl"
                              "--max-time" "600" "-s"
                              "-X" "POST"
                              (concat vv-llama-url "/models/" action)
                              "-H" "Content-Type: application/json"
                              "-d" (vv-llama--json (list (cons "model" model))))))
    (with-current-buffer buf (erase-buffer))
    (set-process-sentinel
     proc (lambda (p _event)
            (when (buffer-live-p (process-buffer p))
              (let ((body (with-current-buffer (process-buffer p)
                            (string-trim (buffer-string)))))
                (message "llama %s %s: %s" action model
                         (if (string-empty-p body) "done" body))))))
    proc))

(defun vv-llama-load (model)
  "Load MODEL into the llama.cpp router (async; big models take a while)."
  (interactive (list (vv-llama--read-model)))
  (vv-llama--router-post "load" model))

(defun vv-llama-unload (model)
  "Unload MODEL from the llama.cpp router (frees RAM/GPU)."
  (interactive (list (vv-llama--read-model)))
  (vv-llama--router-post "unload" model))

(defun vv-llama--sse-filter (proc chunk)
  "Insert content deltas from SSE CHUNK of PROC into its buffer.
Complete lines (terminated by newline) are processed; an incomplete
trailing fragment is kept in `vv-llama--sse-carry' for the next call."
  (let ((buf (process-buffer proc)))
    (when (buffer-live-p buf)
      (with-current-buffer buf
        (let ((data (concat vv-llama--sse-carry chunk)))
          (while (string-match "\n" data)
            (let* ((end (match-end 0))
                   (line (string-trim (substring data 0 (1- end)))))
              (setq data (substring data end))
              (when (string-prefix-p "data: " line)
                (let* ((rest (string-trim (substring line 6)))
                       (obj (unless (or (string= rest "")
                                        (string= rest "[DONE]"))
                              (ignore-errors
                                (json-parse-string rest
                                                   :object-type 'plist
                                                   :array-type 'list)))))
                  (when-let* ((choices (and obj (plist-get obj :choices)))
                              (delta (plist-get (car choices) :delta))
                              (content (plist-get delta :content)))
                    ;; JSON null parses as the symbol :null -- guard with stringp
                    (when (and (stringp content) (not (string-empty-p content)))
                      (goto-char (point-max))
                      (insert content)))))))
          (setq vv-llama--sse-carry data))))))

(defun vv-llama--sentinel (proc _event)
  "Mark the end of the stream in the chat buffer."
  (let ((buf (process-buffer proc)))
    (when (buffer-live-p buf)
      (with-current-buffer buf
        (goto-char (point-max))
        (insert "\n")
        (message "LLM chat: finished")))))

(defun vv-llama-chat (model prompt)
  "Send PROMPT to MODEL on the llama.cpp server and stream the answer.
The answer appears in *LLM Chat*.  With an active region, the region is
the default prompt.  The model list comes from GET /v1/models and falls
back to `vv-llama-default-model' when the server is unreachable."
  (interactive
   (list (vv-llama--read-model)
         (read-string "LLM prompt: "
                      (when (use-region-p)
                        (buffer-substring-no-properties (region-beginning)
                                                        (region-end))))))
  (let* ((buf (get-buffer-create "*LLM Chat*"))
         (payload (vv-llama--json
                   (list (cons "model" model)
                         (cons "messages"
                               (list (let ((m (make-hash-table :test 'equal)))
                                       (puthash "role" "user" m)
                                       (puthash "content" prompt m)
                                       m)))
                         (cons "stream" t)))))
    (with-current-buffer buf
      (setq-local vv-llama--sse-carry "")
      (goto-char (point-max))
      (insert (format "\n=== %s | %s ===\n%s\n\n--> "
                      model (format-time-string "%H:%M:%S") prompt)))
    (display-buffer buf)
    (let ((proc (start-process "llama-chat" buf "curl" "-sN"
                               (concat vv-llama-url "/v1/chat/completions")
                               "-H" "Content-Type: application/json"
                               "-d" payload)))
      (set-process-filter proc #'vv-llama--sse-filter)
      (set-process-sentinel proc #'vv-llama--sentinel)
      proc)))

(defun vv-open-transcript ()
  "Open the full markdown transcript of the current agent-shell session.
The session id is read from the current shell buffer; the matching
transcript is the .md in PiGo/.agent-shell/transcripts whose frontmatter
session_id equals it.  Bound to C-p t."
  (interactive)
  (let ((shell (agent-shell--current-shell)))
    (unless shell (user-error "Not in an agent-shell buffer"))
    (let ((id (map-nested-elt (buffer-local-value 'agent-shell--state shell)
                              '(:session :id))))
      (unless id (user-error "No active session in this shell"))
      (let ((file (vv--find-transcript id)))
        (unless file (user-error "No transcript file for session %s" id))
        (find-file-other-window file)))))

(defun vv--find-transcript (id)
  "Return the transcript file in PiGo/.agent-shell/transcripts whose session_id is ID."
  (let ((dir (expand-file-name ".agent-shell/transcripts" vv-pigo-dir)))
    (when (file-directory-p dir)
      (catch 'hit
        (dolist (name (directory-files dir nil "\\.md\\'" t))
          (let ((path (expand-file-name name dir)))
            (with-temp-buffer
              (insert-file-contents path nil 0 600)
              (when (re-search-forward
                     (concat "session_id: \"" (regexp-quote id) "\"") nil t)
                (throw 'hit path)))))))))

;;--------- VV GLOBAL KEYS -------------------------------------------------
;; C-p i : open PiGo in dired (plain C-p unused per VV)
;; C-p g : git save (commit+push everything, see vv-git-save)
;; C-p m : switch agent-shell session model (vv/set-session-model)
;; C-p l : chat with llama.cpp directly (vv-llama-chat)
;; C-p L : load a model into the llama.cpp router
;; C-p u : unload a model from the llama.cpp router
;; C-p t : open the full transcript of the current agent-shell session
(global-unset-key (kbd "C-p"))
(global-set-key (kbd "C-p i") #'vv-pigo-dired)
(global-set-key (kbd "C-p g") #'vv-git-save)
(global-set-key (kbd "C-p m") #'vv/set-session-model)
(global-set-key (kbd "C-p l") #'vv-llama-chat)
(global-set-key (kbd "C-p L") #'vv-llama-load)
(global-set-key (kbd "C-p u") #'vv-llama-unload)
(global-set-key (kbd "C-p t") #'vv-open-transcript)
