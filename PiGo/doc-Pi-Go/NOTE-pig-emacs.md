# agent-shell (Emacs) + PiG via ACP — Note de configuration

## Verdict

✅ **Ça marche.** Testé sur PiG 0.9.0 + pig-acp 0.2.4 + Emacs 30.2,
décembre 2026. Deux profils validés : utilisateur `clawd` et `rootlub`.

---

## 1. Architecture

```
Emacs (agent-shell)  ←—ACP (JSON-RPC)—→  pig-acp  ←—RPC (JSON Lines)—→  pig --mode rpc
```

- `pig-acp` est un binaire Go autonome (statiquement linked).
- L'éditeur lance `pig-acp` ; `pig-acp` lance `pig --mode rpc` par session.
- Chaque ligne RPC = un objet JSON + `\n` (stdin = commandes, stdout = réponses).
- Un seul processus pig-acp par `$HOME` (écrit `session-map.json`).

---

## 2. Installation

### 2.0 Emacs conf files

**Essential conf files** (copy to `~/.emacs.d/` or use `--init-directory`):

- `early-init.el` — minimal-emacs.d base (James Cherti)
- `init.el` — minimal-emacs.d base (James Cherti)
- `pre-early-init.el` — your customizations (before early-init)
- `post-init.el` — your customizations (after init)

**Two ways to use them**:

1. **Copy to `~/.emacs.d/`**:
   ```sh
   cp emacs-conf-files/*.el ~/.emacs.d/
   ```

2. **Use `--init-directory`** (keep conf files separate):
   ```sh
   emacs --init-directory ~/PiGo/emacs-conf-files/
   ```

**Note**: The minimal-emacs.d project provides `init.el` and `early-init.el`. Your customizations go in `pre-early-init.el` and `post-init.el` (do not modify `init.el` or `early-init.el`).

### 2.1 Paquets Emacs

**MELPA cassé** (décembre 2026) : le tarball `acp` est inexistant
(`acp-20261121.1211.tar: Not found`). Solution : cloner depuis GitHub.

```sh
cd ~/.emacs.d
git clone https://github.com/xenodium/acp.el.git acp
git clone https://github.com/xenodium/shell-maker.git shell-maker
git clone https://github.com/xenodium/agent-shell.git agent-shell
```

⚠️ Supprimer les vieux paquets elpa s'ils existent (conflits de chargement) :
```sh
rm -rf ~/.emacs.d/elpa/agent-shell-* ~/.emacs.d/elpa/acp-* ~/.emacs.d/elpa/shell-maker-*
rm -f ~/.emacs.d/eln-cache/*/agent-shell-*.eln ~/.emacs.d/eln-cache/*/acp-*.eln
```

### 2.2 pig-acp

```sh
pig install npm:@pi-in-go/pigpen-acp
pig acp install
# → ~/.local/bin/pig-acp
```

Vérification : `pig-acp --version` → `pig-acp 0.2.4 (ACP protocol version 1)`

---

## 3. Configuration Emacs — `post-init.el`

```elisp
(dolist (dir '("acp" "shell-maker" "agent-shell"))
  (add-to-list 'load-path (expand-file-name dir user-emacs-directory)))

(use-package agent-shell
  :ensure nil
  :config
  ;; Commande pig-acp avec chemin absolu
  (setq agent-shell-pi-acp-command
        '("/home/clawd/.local/bin/pig-acp"
          "--pig" "/home/clawd/.local/bin/pig"))

  ;; Environnement pour pig-acp et son processus pig enfant
  (setq agent-shell-pi-environment
        '("HOME=/home/clawd"
          "PIG_HOME=/home/clawd/.pig"
          "XDG_CONFIG_HOME=/home/clawd/.config"
          "PI_PROVIDER=llama.cpp"
          "PI_MODEL=unsloth/Qwen4-35B-A3B-GGUF:Q4_K_M"
          "PATH=/home/clawd/.config/nvm/versions/node/v26.15.1/bin:/home/clawd/.local/bin:/usr/local/bin:/usr/bin:/bin"))

  ;; Redéfinir la config agent pour injecter le modèle par défaut
  ;; (sinon pig-acp ne sait pas quel modèle utiliser pour l'inférence)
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
     :install-instructions "See https://github.com/badlogic/pi-mono/tree/main/packages/coding-agent"))

  ;; Rejouer tout l'historique à la reprise de session
  (setq agent-shell-session-restore-verbosity 'full))
```

Lancement : `M-x agent-shell-pi-start-agent`

---

## 4. Problèmes résolus (décembre 2026)

### 4.1 MELPA tarball manquant

Le paquet `acp` sur MELPA pointe vers un tarball inexistant.
**Fix** : cloner les 3 repos depuis GitHub, `:ensure nil`, `load-path`.

### 4.2 Vieux paquets elpa en conflit

Emacs chargeait les versions elpa (décembre 23) au lieu des clones git.
**Fix** : `rm -rf ~/.emacs.d/elpa/{agent-shell,acp,shell-maker}-*`

### 4.3 pig ne trouve pas le modèle en mode RPC

**Symptôme** : `pig has no model or API key configured`

**Cause** : `pig --mode rpc` n'initialise pas le catalogue de modèles.
`settings.json` avec `defaultProvider`/`defaultModel` est ignoré.
**Fix** : variables `PI_PROVIDER` + `PI_MODEL` dans l'environnement.

### 4.4 pig-acp ne sait pas quel modèle utiliser pour l'inférence

**Symptôme** : la session se crée, mais le premier prompt échoue avec
"pig has no model or API key configured".

**Cause** : `session/new` retourne `currentValue: "unknown/unknown"` pour
le modèle. pig-acp ne sélectionne pas automatiquement le modèle. Il faut
envoyer `session/set_model` avant le premier `session/prompt`.

**Fix** : rédéfinir `agent-shell-pi-make-agent-config` avec
`:default-model-id` — agent-shell envoie alors `session/set_model` avant
le premier prompt.

### 4.5 `XDG_CONFIG_HOME` écrase `HOME` (multi-utilisateur)

**Symptôme** : pig lit la config dans `/home/rootlub/.config/pig/` au lieu
de `/home/clawd/.pig/`.

**Cause** : pig utilise `XDG_CONFIG_HOME` (défini par le session manager
graphique) en priorité sur `HOME`.

**Fix** : définir `XDG_CONFIG_HOME=/home/clawd/.config` dans
`agent-shell-pi-environment`.

### 4.6 `PIG_HOME` pour le session-map

pig-acp stocke son `session-map.json` dans `$PIG_HOME/pig-acp/`.
**Fix** : définir `PIG_HOME=/home/clawd/.pig` dans l'environnement.

---

## 5. Configuration fichiers pig

| Fichier | Contenu |
|---|---|
| `~/.pig/agent/auth.json` | Provider `llama.cpp`, key `"llama"`, `LLAMA_BASE_URL=http://192.168.122.1:8001` |
| `~/.pig/agent/settings.json` | `defaultProvider: "llama.cpp"`, `defaultModel: "unsloth/Qwen4-35B-A3B-GGUF:Q4_K_M"` |
| `~/.pig/agent/models-store.json` | Catalogue auto-refreshé par llama.cpp |

Pas de vrai login requis — la clé `"llama"` est un placeholder.

---

## 6. Multi-utilisateur — lancer Emacs clawd depuis rootlub

### Procédure complète (depuis un terminal rootlub)

```bash
# 1. Accorder l'accès X au serveur X de rootlub (nécessaire après chaque reboot)
xhost +SI:localuser:clawd

# 2. Lancer Emacs en tant que clawd
sudo -u clawd DISPLAY=:0 emacs
```

⚠️ **Le `xhost` est perdu à chaque reboot/login.** Il faut le relancer.
(La tentative `~/.xprofile` ne fonctionne pas sur cette configuration LXQt/Openbox.)

### sudoers NOPASSWD (déjà configuré)

```bash
# Fichier : /etc/sudoers.d/clawd-access
rootlub ALL=(clawd) NOPASSWD: ALL
```

Cela permet à rootlub de lancer n'importe quelle commande en tant que clawd
sans mot de passe. clawd n'a toujours pas de sudo lui-même.

### Isolation

- clawd n'a **pas de sudo** (`sudo: I'm sorry clawd. I'm afraid I can't do that`)
- rootlub peut lancer des processus en tant que clawd via `sudo -u clawd`
- Les deux partagent le groupe `clawd` pour les permissions fichiers
- Un seul processus pig-acp par `$HOME` — ne pas lancer deux Emacs agent-shell

### Permissions fichiers (déjà en place)

| Chemin | Permission | Raison |
|---|---|---|
| `/home/clawd/.emacs.d/` | `770` | Emacs lit/écrit sa config |
| `/home/clawd/.local/` | `750` | Accès aux binaires pig/pig-acp |
| `/home/clawd/.pig/` | `775` | pig lit auth.json, écrit sessions |
| `/home/clawd/.pig/agent/` | `2775` (setgid) | Hérite du groupe clawd |
| `/home/clawd/.pig/agent/sessions/` | `770` | pig écrit les sessions |
| `/home/clawd/.pig/pig-acp/` | `2775` (setgid) | pig-acp écrit session-map |
| `/home/clawd/.pig/cache/` | `770` + `g+rw` fichiers | Lock files |

---

## 7. TODO — Avertissements utilisateur

### 7.1 Répertoire de travail

**L'utilisateur doit se placer dans `/home/clawd/PiGo/` avant de lancer la session.**

Sinon, pig-acp crée la session dans le mauvais répertoire et l'agent ne trouve
pas les fichiers du projet.

Idéalement : un avertissement dans agent-shell au démarrage si le `cwd` n'est
pas `/home/clawd/PiGo/`.

### 7.2 Modèle llama.cpp non chargé

Si le serveur llama.cpp (`192.168.122.1:8001`) n'est pas démarré ou le modèle
n'est pas chargé, pig ne peut pas faire d'inférence.

**Solution éprouvée** (depuis un terminal, en tant que clawd) :

```bash
pig
```

Puis dans l'interface pig :

1. `/login llama.cpp`
   - URL : `http://192.168.122.1:8001`
   - API key : `dummy api key` (n'importe quelle valeur, non vérifiée)
   - `ESC` pour valider

2. `/llama` → choisir le modèle dans la liste → `ESC`

3. `/model` → sélectionner le modèle chargé → `ESC`

Ensuite `ESC` pour quitter pig. Le modèle est maintenant configuré et
les sessions agent-shell fonctionneront.

**Note** : cette procédure n'est nécessaire qu'au premier démarrage ou après
un changement de modèle côté llama.cpp. La config est persistée dans
`~/.pig/agent/auth.json` et `~/.pig/agent/settings.json`.

---

## 8. Options utiles

### Historique complet à la reprise

```elisp
(setq agent-shell-session-restore-verbosity 'full)
```

| Valeur | Comportement |
|---|---|
| `'minimal` | Titre uniquement |
| `'last` | Dernier prompt + réponse |
| `'first-last` | Premier + dernier (défaut) |
| `'full` | Toute la conversation |

### Transcripts markdown

agent-shell enregistre un transcript dans `<project>/.agent-shell/transcripts/`.
Désactiver : `(setq agent-shell-transcript-file-path-function nil)`

### Warning inoffensif

Le message stderr `"No models available. Use /login..."` apparaît même quand
tout fonctionne. C'est pig qui n'arrive pas à rafraîchir le catalogue en mode
RPC — le modèle est résolu via `PI_MODEL` + `session/set_model`.

---

## 9. Debug

### Test CLI (sans Emacs)

```sh
{
echo '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":1,"clientCapabilities":{"fs":{"readTextFile":true,"writeTextFile":true}}}}'
sleep 3
echo '{"jsonrpc":"2.0","id":2,"method":"session/new","params":{"cwd":"/home/clawd/PiGo","mcpServers":[]}}'
sleep 8
} | /home/clawd/.local/bin/pig-acp --pig /home/clawd/.local/bin/pig
```

### RPC direct pig

```sh
echo '{"id":"1","type":"get_state"}' | pig --mode rpc
```

### Vérifier l'environnement d'un pig-acp en cours

```sh
cat /proc/$(pgrep -f pig-acp)/environ | tr '\0' '\n' | grep -E "HOME|PIG|PI_|XDG|PATH"
```

---

## 10. Commandes agent-shell

| Commande | Action |
|---|---|
| `M-x agent-shell-pi-start-agent` | Démarrer une session Pi/PiG |
| `M-x agent-shell-restart` | Redémarrer la session courante |
| `M-x agent-shell-prompt-compose` | Composer un prompt depuis n'importe quel buffer |
| `TAB` | Naviguer entre les sections |
| `RET` | Déplier/replier une section |
| `C-c C-c` (compose buffer) | Envoyer le prompt |

---

## 11. Project Vision — Agentic Work Environment

### Philosophy

**VM = seed, not server**
- A VM template, copied and used asynchronously
- All instances share the same architecture
- No multi-user access by default
- Designed for local AI, open weights, privacy, energy saving

**rootlub = dev branch**
- Personal design account
- Architecture is designed here, iteration happens here
- Stable improvements are pushed to rootshare

**rootshare = release branch**
- Generic admin account
- No security concerns (sandbox)
- Easy use of agent features
- "Production" version of the architecture

**clawd = agent sandbox**
- No sudo, isolated
- Works autonomously
- Everything is reviewed by a root user before acceptance

### Emacs + org-mode = the major innovation

Emacs is not just an interface. It's an **architecture**:

1. **Filesystem as network** (Karpathy paradigm)
   - Files are not isolated — they are linked (hyperlinks, references)
   - Every operation can become a function
   - Literate programming: code + documentation + interaction = one document

2. **org-mode = unified workspace**
   - Runnable code blocks (like Jupyter cells)
   - Agent can execute them
   - Results embedded in the document
   - No distinction between "code", "docs", "chat with agent"

3. **agent-shell = the interface**
   - Not just a chat window
   - Emacs provides: project management, navigation, version control, execution
   - Agent works *inside* this structure

### The role of Git

Git is not for traditional "collaboration" (multiple people editing simultaneously). It's for:

1. **Review** — "what did the agent do?" → `git log`, `git diff`
2. **Revert** — "that broke it" → `git revert`, `git checkout`
3. **Ownership** — user keeps total control
4. **Propagation** — rootlub → rootshare (dev → release)

### `@VV` convention

`# @VV:clawd <remark>` is a **communication marker** (not a git filter):
- Helps distinguish user remarks from agent output
- Puts remarks in the context of the file to improve
- Agent **must** take marked remarks into account (priority)
- But can modify other files freely
- Not a git filter — all files are versioned equally

### Workflow

```
rootlub designs architecture
        ↓
clawd works autonomously
        ↓
Everything reviewed by root user
        ↓
When stable → lives in rootshare
```

User stays in rootlub session. Never switches to clawd's terminal.
Emacs agent-shell is the single interface.

### Next steps

- [ ] Git workflow (review mechanism)
- [ ] Org-mode integration with agent-shell — **priority: find markdown→org converter**
- [ ] Define "common architecture" (folder structure, templates)
- [ ] Observe sessions → derive guidelines → agent system prompt

---

## Références

| Source | URL / Chemin |
|---|---|
| Page officielle PiG | https://pi-in-go.dev/integrations/agent-shell/ |
| Repo agent-shell | https://github.com/xenodium/agent-shell |
| Repo acp.el | https://github.com/xenodium/acp.el |
| Repo shell-maker | https://github.com/xenodium/shell-maker |
| Docs PiG ACP | `/home/clawd/.pig/docs/bundle-79b4c26597c9682f/packages.md` |
| Docs RPC | `/home/clawd/.pig/docs/bundle-79b4c26597c9682f/rpc.md` |
| Docs env vars | `/home/clawd/.pig/docs/bundle-79b4c26597c9682f/environment-variables.md` |