;;; FILENAME.el --- DESCRIPTION -*- no-byte-compile: t; lexical-binding: t; -*-

(message ">>>  pre-early-init LOADING  <<<")


;; TODO 
;; (add-to-list 'desktop-locals-to-save )



(setq minimal-emacs-ui-features                              ;; minimal-emacs (voir init.el)
      '(context-menu menu-bar tool-bar dialogs tooltips))
(setq inhibit-startup-screen 1)
(setq desktop-path '("~/.emacs.d/"))

(set-cursor-color "pink") ;;

;; Custom startup screen: show the PiGo dashboard (defined in post-init.el).
;; NOTE: early-init.el sets `initial-buffer-choice' to nil AFTER loading this
;; file, so the setting below is CLOBBERED and has no effect here.  The real,
;; effective setting lives in post-init.el (see the "SAFETY NET" block there).
;; This line is kept only to document the intent.
(setq initial-buffer-choice (lambda () (vv-pigo-start-buffer)))

;; CRITICAL: default 0 = wait forever for a selection owner that never
;; replies -> Emacs main loop freezes (no C-g, no mouse). 1s gives up gracefully.
(setq x-selection-timeout 1000)


;;(setq scroll-margin 10)
;; (add-hook 'resize-window-hook
;;           (lambda ()
;;             (message "mon resize-hook")
;;           ))


(setq org-agenda-files '("~/.emacs.d/marginalia"
                         "~/Documents/NOTES"
                         "~/Documents/NOTES/small-notes"))
(setq  org-agenda-window-setup 'other-window)                         

;;####################################################################################
;;############	         POSITION, GEOMETRY, FONT SIZE        ########################
;;####################################################################################

(setq initial-frame-alist
      '((top . 1) (left . 1) (width . 180) (height . 50)))
(custom-set-faces
 '(default ((t (:inherit nil 
                         :slant normal :weight normal :height 105 :width normal :foundry "unknown"
                         :family "DejaVu Sans Mono")))))


(setq auto-hscroll-mode 'current-line) ;; garde le début de ligne visible en mode truncate-lines
(setq scroll-preserve-screen-position t)
(setq isearch-allow-scroll 'unlimited)





;; ===== AFFICHAGE ================================================


(defvar vv-wnd-min-w 25)
(defvar vv-ibuffer-width 30)
(defvar vv-enlarge-delta 20)
(defvar vv-enlarge-thresh 80)
(setq window-min-width vv-wnd-min-w)

(global-set-key (kbd "s-=") 'vv-enlarge)            ;; ENLARGE WIN

(global-set-key (kbd "C-=") 'text-scale-increase)            ;; ZOOM IN
(global-set-key (kbd "C--") 'text-scale-decrease)            ;; ZOOM OUT

(set-default 'truncate-lines t)
(global-set-key (kbd "C-t") 'toggle-truncate-lines) ;; / C-w = wrap visual-line-mode
(global-unset-key (kbd "C-w"))                               ;; WORD WRAP (VISUAL-LINE)


(global-set-key (kbd "C-w") 'visual-line-mode)

(global-set-key (kbd "C-S-<iso-lefttab>") 'tab-line-mode)    ;; SOUS-ONGLETS (tab-line) 



(setq text-scale-mode-step 1.1) ;; ZOOM : facteur (texte) [voir aussi config scroll infra]
(setq-default line-spacing 0.20)
;; (set-face-attribute 'default "DejaVu 12" nil t) marche pas (mauvais params)...

;; -------- SCROLL : vitesse et fluidité ------------------

(setq scroll-conservatively            101
      mouse-wheel-follow-mouse         't
      mouse-wheel-progressive-speed    nil
      ;; Scroll 1 line at a time, instead of default 5
      ;; Hold shift to scroll faster and meta to scroll very fast
      mouse-wheel-scroll-amount        '(1 ((shift) . 3) ((meta) . 6)))

(pixel-scroll-mode)
(pixel-scroll-precision-mode)



;;####################################################################################
;;############	         MODES	         #############################################
;;####################################################################################

(winner-mode t)             ;; C-c <left> pour annuler la modification des fenêtres
(cua-mode 1)                ;; C-c, C-v, etc
(menu-bar-mode 1)           ;; garder visibles les menus déroulants => bookmarks etc
(tab-bar-mode 1)            ;; onglets visibles
(tool-bar-mode 0)           ;; 
;; (desktop-save-mode 1)    ;; incompatible avec perspective...
(window-divider-mode 1)
(context-menu-mode 1)
(column-number-mode 1)
;;(global-company-mode 0)      ;; éviter conflit avec corfu

;;####################################################################################
;;############	        RACCOURCIS	       ###########################################
;;####################################################################################

;; MÉMO  s = touche super (windows) / S = shift

;; #######    NAVIGATION FENETRES (markdown et org => outline) #######################

;; RAPPEL
;; C-x 0 = fermer window ; C-x 3 = ouvrir à droite ; C-x 2 = ouvrir en bas

;; changer raccourci winner-mode
(global-set-key (kbd "s-d") 'vv-dedicate)
(global-set-key (kbd "s-!") 'org-remark-open)

(global-set-key (kbd "s-<") 'vv-consult-favoris-racc)   ;; @NAVIG favoris raccourcis
(global-set-key (kbd "s->") 'vv-consult-raccourcis)   ;; @NAVIG tous raccourcis

(global-set-key (kbd "s-i") 'vv-charge-persp-ibuff) ;; @NAVIG persp-ibuffer
(global-set-key (kbd "s-r") 'vv-recharge) ;; @NAVIG recharge post-init et persp-ibuffer


(global-unset-key (kbd "C-x b")) 
(global-unset-key (kbd "C-x C-b"))
(global-set-key (kbd "C-x C-b") 'consult-buffer)  ;; @NAVIG


(global-set-key (kbd "C-s-<left>") 'windmove-left)    ;; @NAVIG
(global-set-key (kbd "C-s-<right>") 'windmove-right)
(global-set-key (kbd "C-s-<up>") 'windmove-up)
(global-set-key (kbd "C-s-<down>") 'windmove-down)

;; 
(global-set-key (kbd "C-c <right>") 'buf-move-right)  ;; @NAVIG  déplacer le buffer à droite
(global-set-key (kbd "C-c <left>") 'buf-move-left)    ;; déplacer le buffer à gauche

(global-set-key (kbd "C-o") 'find-file-other-window)  ;; OUVRIR AUTRE FENETRE


;; ===== NAVIGATION PLAN / RECHERCHE (markdown et org => mode outline) ========


(global-set-key (kbd "s-m") 'consult-outline)    ;; @NAVIG m = menu ; marche aussi pour le code (el...)
(global-set-key (kbd "s-<up>") 'outline-up-heading) ;; @NAVIG
(global-set-key (kbd "s-<right>") 'outline-forward-same-level) ;; @NAVIG
(global-set-key (kbd "s-<left>") 'outline-backward-same-level)  ;; @NAVIG

;;	=====    ORG NAVIGATION / EDITION STRCUTURE  ===================

(setq org-startup-indented 1)     ;; assurer l'indentation
(setq org-support-shift-select t) ;; permet la sélection avec shift + flèches et ctrl 

(global-set-key (kbd "C-S-x") 'org-cut-subtree)                        ;; 
(global-set-key (kbd "C-S-v") 'org-paste-subtree)                      ;; 

;; (global-set-key (kbd "s-j") 'org-goto) ;; remplacé par consult-outline
(setq org-goto-interface 'outline-path-completion org-goto-max-level 2) ;;
(global-set-key (kbd "s-<kp-0>") 'org-num-mode)		 ;; désactive les numéros de titre qui apparaissent par moments (avec Doom ou certains thèmes)...



;; ===== SHELL ================================================

(global-set-key (kbd "C-x t") 'eshell) ;; eshell par défaut => gère mieux les interactions

;; ===== LSP-UI-IMENU  ===========================================

;; (global-set-key (kbd "s-u") 'lsp-ui-imenu)               ;; outline des objets et modules pour rust et autres lges            

;; ===== CONSULT / BOOKMARKS / IBUFFER ================================================

;; voir aussi package bookmarks-menu

(global-set-key (kbd "s-b") 'consult-bookmark) ;; @NAVIG = bookmark-jump             ;; BOOKMARKS OUVRIR (avec complétion comme C-x C-f)
(global-unset-key (kbd "C-b"))                          
(global-set-key (kbd "C-b") 'bookmark-set)               ;; AJOUTER BOOKMARK
;;(global-set-key (kbd "s-b") 'bookmark-bmenu-list)	     ;; BOOKMARKS MENU BUFFER

;; ===== KIRIGAMI (fold) ========================================

(global-set-key (kbd "s-k") 'vv-kirigami)          ;;    Open fold at point
(global-set-key (kbd "s-o") 'kirigami-open-fold)          ; Open fold at point
(global-set-key (kbd "s-O") 'kirigami-open-fold-rec)      ; Open fold recursively
(global-set-key (kbd "s-c") 'kirigami-close-fold)         ; Close fold at point
(global-set-key (kbd "s-a") 'kirigami-close-folds)  ;; @NAVIG Close all folds


(global-set-key (kbd "s-f") 'vv-search-buff)

(global-set-key (kbd "<f5>") #'deadgrep)

(global-unset-key (kbd "C-M-F"))                     
(global-set-key (kbd "C-M-f") 'rgrep)

;; -----------  REMPLACEMENT  -----------------------------

(global-unset-key (kbd "M-h"))                       
(global-set-key (kbd "M-h") 'query-replace)          ;;  @RECH REMPLACEMENT
(global-set-key (kbd "s-e") 'wgrep-change-to-wgrep-mode) ;; @RECH 

;; ######  EDITION ################################################################

(global-unset-key (kbd "M-d"))

;; marche pas vraiment... voir package zones.el
(define-key global-map (kbd "<C-mouse-1>") 'mouse-set-secondary)
(define-key global-map (kbd "<C-down-mouse-1>") 'mouse-drag-secondary)

(define-key global-map (kbd "<S-down-mouse-1>") 'mouse-save-then-kill) ;; sélection shift + clic

(global-unset-key (kbd "C-x h"))                     ;; pour recherche/remplacement dans org
(global-set-key (kbd "s-w") 'read-only-mode)	     ;; READ ONLY

(global-unset-key (kbd "C-a"))
(global-set-key (kbd "C-a") 'mark-whole-buffer)      ;; SELECT ALL

(global-unset-key (kbd "C-z"))                       
(global-set-key (kbd "C-z")   'undo-fu-only-undo)    ;; UNDO
(global-set-key (kbd "C-S-z") 'undo-fu-only-redo)    ;; UNDO 

(global-unset-key (kbd "C-S-q"))                     
(global-set-key (kbd "C-q") 'kill-current-buffer)           ;; QUIT (fermer buffer)   
(global-unset-key (kbd "C-S-q"))                     
(global-set-key (kbd "C-S-q") 'save-buffers-kill-terminal)  ;; QUIT (fermer Emacs)



;;####################################################################################
;;############	        VV-FONCTIONS (built-in => custom)	       ###################
;;####################################################################################



;; Recherche dans plusieurs buffers avec filtre / nom fichier (regex)
;; et regroupement des occurrences
(defun vv-search-buff ()
    "ibuffer => trouver fichiers contenant telle expression"
    (interactive)
    (let ((query (if isearch-regexp
               isearch-string
             (regexp-quote isearch-string))))
      (isearch-update-ring isearch-string isearch-regexp)
      (let (search-nonincremental-instead)
        (ignore-errors (isearch-done t t)))
      (setq nomfenetre (concat "BUFF" query))
      (message nomfenetre)                     ;; je peux afficher la variable mais pas l'utiliser pour le nom de la fenêtre...
      (make-frame '((name . "RECH")))
      (select-frame-by-name "RECH")
      (ibuffer)
      ;; (persp-ibuffer)                       ;; marche pas... on filtre par perspective
      (ibuffer-filter-by-content query)
      (ibuffer-mark-by-content-regexp query)
      (ibuffer-do-occur query)
      (ibuffer-pop-filter)
      ))


(use-package isearch                ;; https://blog.chmouel.com/posts/emacs-isearch/
  :ensure nil
  :defer t
  :config
  (defun vv-occur-from-isearch ()
	(interactive)
	(let ((query (if isearch-regexp
			         isearch-string
			       (regexp-quote isearch-string))))
	  (isearch-update-ring isearch-string isearch-regexp)
	  (let (search-nonincremental-instead)
		(ignore-errors (isearch-done t t)))
	  (occur query)))
  :bind
  (:map isearch-mode-map
		("C-o" . vv-occur-from-isearch)))

;; use selection to search
(defadvice isearch-mode (around isearch-mode-default-string (forward &optional regexp op-fun recursive-edit word-p) activate)
  (if (and transient-mark-mode mark-active (not (eq (mark) (point))))
	  (progn
		(isearch-update-ring (buffer-substring-no-properties (mark) (point)))
		(deactivate-mark)
		ad-do-it
		(if (not forward)
			(isearch-repeat-backward)
		  (goto-char (mark))
		  (isearch-repeat-forward)))
	ad-do-it))


;; ############      MOVE BUFFER TO WINDOW      ####################################################

(use-package windmove)
(defun buf-move-left ()
"Swap the current buffer and the buffer on the left of the split.
If there is no split, ie now window on the left of the current
one, an error is signaled."
  (interactive)
  (let* ((other-win (windmove-find-other-window 'left))
	 (buf-this-buf (window-buffer (selected-window))))
    (if (null other-win)
        (error "No left split")
      ;; swap top with this one
      (set-window-buffer (selected-window) (window-buffer other-win))
      ;; move this one to top
      (set-window-buffer other-win buf-this-buf)
      (select-window other-win))))

(defun buf-move-right ()
  "Swap the current buffer and the buffer on the right of the split.
If there is no split, ie now window on the right of the current
one, an error is signaled."
  (interactive)
  (let* ((other-win (windmove-find-other-window 'right))
	 (buf-this-buf (window-buffer (selected-window))))
    (if (null other-win)
        (error "No right split")
      ;; swap top with this one
      (set-window-buffer (selected-window) (window-buffer other-win))
      ;; move this one to top
      (set-window-buffer other-win buf-this-buf)
      (select-window other-win))))


(defun split-window-sensibly-prefer-horizontal (&optional window)
"Based on `split-window-sensibly', but prefers to split WINDOW side-by-side."
  (let ((window (or window (selected-window))))
    (or (and (window-splittable-p window t)
         ;; Split window horizontally
         (with-selected-window window
           (split-window-right)))
    (and (window-splittable-p window)
         ;; Split window vertically
         (with-selected-window window
           (split-window-below)))
    (and
         ;; If WINDOW is the only usable window on its frame (it is
         ;; the only one or, not being the only one, all the other
         ;; ones are dedicated) and is not the minibuffer window, try
         ;; to split it horizontally disregarding the value of
         ;; `split-height-threshold'.
         (let ((frame (window-frame window)))
           (or
            (eq window (frame-root-window frame))
            (catch 'done
              (walk-window-tree (lambda (w)
                                  (unless (or (eq w window)
                                              (window-dedicated-p w))
                                    (throw 'done nil)))
                                frame)
              t)))
     (not (window-minibuffer-p window))
     (let ((split-width-threshold 0))
       (when (window-splittable-p window t)
         (with-selected-window window
               (split-window-right))))))))


(defun split-window-really-sensibly (&optional window)
  (let ((window (or window (selected-window))))
    (if (> (window-total-width window) (* 2 (window-total-height window)))
        (with-selected-window window (split-window-sensibly-prefer-horizontal window))
      (with-selected-window window (split-window-sensibly window)))))

(setq split-window-preferred-function 'split-window-really-sensibly)



(message ">>>  pre-early-init LOADED  <<<")
