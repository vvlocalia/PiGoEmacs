# HELP-PIG — Aide-mémoire PiG (Pi/Go)

Résumé des infos trouvées sur le fonctionnement de PiG, à l'usage des
sessions futures. VM Lubuntu, décembre 2026.

## 1. Documentation

| Élément | Chemin |
|---|---|
| **Docs PiG (bundle courant)** | `/home/clawd/.config/pig/docs/bundle-79b4c26597c9682f/` |
| Docs (miroir dans l'installation agent) | `~/.pig/docs/` |
| Receipt d'installation | `~/.config/pig/install-receipt` |
| Lease du bundle docs | `~/.config/pig/docs/bundle-*.lease` |

Le bundle contient ~54 fichiers `.md`. Les plus utiles pour l'extension de
PiG :

- `README.md` — point d'entrée, router vers les autres docs.
- `concepts.md` — modèle Package vs Piglet.
- `packages.md` — **référence de `pig install`** (installation de paquets).
- `extend-pig.md` — les 7 « rungs » (niveaux d'extension), du plus simple
  (fichiers de contexte) au plus lourd (fork du source PiG).
- `extensions.md` — écriture d'extensions (PiG : Go > Rust > Python ;
  TypeScript aussi supporté via la cellule Node).
- `divergences.md` — **liste D1…D6xx des écarts assumés avec Pi**
  (ex. D70 : l'état module se réinitialise à chaque remplacement de
  session ; D93 : `/reload` réévalue les modules ES modifiés).
- `custom-provider.md`, `models.md`, `providers.md` — modèles et fournisseurs.
- `compaction.md`, `sessions.md`, `session-format.md` — sessions.
- `install.md`, `troubleshooting.md`, `cli-integration.md`, `mcp.md`,
  `codemode.md`, `sdk.md`, `extension-api.md`, `tui.md`, `themes.md`,
  `skills.md`, `prompt-templates.md`, `keybindings.md`, `settings.md`,
  `config.md`, `trust.md`, `security.md`, `environment-variables.md`.

**Règle du bundle** : c'est une référence suffisante — ne pas chercher un
checkout source PiG ni copier des extensions installées, sauf demande
explicite. Auteurs d'extensions : projet autonome dans le workspace
courant, validé avec `pig install <path> --validate-only --json`.

## 2. Arborescence runtime PiG

| Chemin | Rôle |
|---|---|
| `~/.pig/agent/settings.json` | Réglages (liste `packages`, `defaultProvider`, `defaultModel`) |
| `~/.pig/agent/auth.json` | Identifiants fournisseurs |
| `~/.pig/agent/models-store.json` | Catalogue de modèles (écrit par le provider llama.cpp à chaque refresh) |
| `~/.pig/agent/npm/` | Paquets installés (`package.json`, `node_modules/`) |
| `~/.pig/agent/sessions/` | Sessions (un dossier par projet, JSONL) |
| `~/.pig/agent/crash-output/`, `exit.log` | Diagnostics de crash |
| `~/.pig/cache/cells/node/` | Cellules Node (processus qui exécutent les extensions TypeScript) |
| `~/.config/pig/` | Config harness (docs, state, install-receipt) |

⚠️ PiG ne lit **jamais** `~/.pi` ni `.pi/` pour sa config (divergence D2) —
sauf fichiers lus par des paquets tiers (ex. `pi-searxng` lit
`~/.pi/searxng.json`, convention héritée de Pi).

## 3. Système de paquets (`pig install`)

- `pig install ./local-package` ou `pig install git:https://…` (avec
  `@tag#subdirectory=…` possible) — enregistre le paquet dans settings ;
  la découverte normale charge ensuite ses membres activés.
- Un paquet peut porter : extensions, skills, prompts, themes, hooks,
  définitions MCP, environnements d'agent, agents cross-tool.
  **Un paquet ne contient et n'active jamais de Piglet.**
- Layout standard : `package.json` + dossiers `extensions/`, `skills/`,
  `prompts/`, `themes/`, `hooks/`, `mcp/`, `.devcontainer/` à la racine.
- Le bloc `pi` de `package.json` sélectionne les membres explicitement ;
  bloc additionnel `pig` pour hooks/mcp/agentEnvironments. Sans bloc,
  auto-découverte par dossiers.
- Validation sans installer : `pig package validate ./pkg [--json]`.
- Validation d'extension : `pig install ./dir --validate-only --json`.
- Inspection : `pig list`, `pig status --json`.
- Changelog : `CHANGELOG.md` à la racine du paquet, affiché au lancement
  suivant si `version` a augmenté (réglage `extensionChangelogVersions`).
- Skills : noms dupliqués → premier valide gardé + warning ; les skills
  projet (`.agents/skills`) exigent la confiance du projet.

## 4. Extensions sous PiG

- Langages : **Go (préféré)**, Rust, Python, Lisp — plus **TypeScript/Node**
  (PiG embarque un runtime Node ; les extensions `.ts`/`.js` de type Pi sont
  exécutées verbatim via une cellule Node : process `node-cell.mjs` avec
  `manifest.json`).
- Chargement : dossiers avec `index.ts`/`index.js` en top-level, fichiers
  top-level `.ts`/`.js`, ou manifeste `pi.extensions` dans `package.json`.
- Scaffolding : `pig extension init <dir> --lang go|python|rust|lisp`.
- Chargement ad hoc : `pig -e <dir>` ; paquets : `pig install <source>`.
- API : `pi.registerTool({ name, description, parameters (TypeBox), execute,
  renderCall, renderResult })` — voir `extension-api.md` et `examples/`.
- `divergences.md` est LA référence des pièges (D70 état module, D93
  `/reload`, D198 pas de Codec dans les SDK non-Node, etc.).

## 5. Commandes utiles rencontrées/vérifiées

```bash
pig install npm:pi-searxng        # installation de paquet (fait ici)
pig install <dir> --validate-only --json
pig package validate <dir>
pig list ; pig status --json ; pig diagnose
pig extension init <dir> --lang go
```

## 6. Configuration llama.cpp (provider local)

Environnement : VM Lubuntu, llama.cpp sur l'hôte à `192.168.122.1:8001`.

### Fichiers de configuration persistante

| Fichier | Contenu | Rôle |
|---|---|---|
| `~/.pig/agent/auth.json` | Provider `llama.cpp` : type `api_key`, clé `"llama"`, env `LLAMA_BASE_URL=http://192.168.122.1:8001` | Authentification (pas de vraie clé API requise) |
| `~/.pig/agent/settings.json` | `"defaultProvider": "llama.cpp"`, `"defaultModel": "unsloth/Qwen4-35B-A3B-GGUF:Q4_K_M"` | Modèle par défaut — évite de re-sélectionner à chaque session |
| `~/.pig/agent/models-store.json` | Catalogue auto-refreshé par le provider llama.cpp | Liste des modèles disponibles |

### Pièges résolus (décembre 2026)

#### 1. Modèle non mémorisé entre sessions

Sans `defaultProvider`/`defaultModel` dans `settings.json`, pig ne mémorisait
pas le modèle entre les sessions. Les variables d'environnement `PI_MODEL`
et `PI_PROVIDER` ne s'appliquent qu'au processus courant (session active).
Le symptôme : invite de sélection de modèle à chaque `/new` ou reprise.

**Correction** : ajouter les deux clés dans `~/.pig/agent/settings.json`.

#### 2. pig-acp (ACP/Editeurs) ne trouve pas le modèle

**Symptôme** : `pig has no model or API key configured` quand Emacs lance
`pig-acp` via agent-shell.

**Cause** : `pig --mode rpc` ne charge pas le catalogue de modèles au démarrage
(contrairement à `pig --list-models`). Les réglages `defaultProvider` /
`defaultModel` dans `settings.json` sont **ignorés** en mode RPC. pig démarre
avec `model: unknown`, pig-acp détecte cet état et refuse la session.

**Correction** (2 parties) :
1. Passer `PI_PROVIDER` et `PI_MODEL` comme variables d'environnement.
2. Définir `:default-model-id` dans la config agent-shell pour que
   `session/set_model` soit envoyé avant le premier prompt.

```elisp
(setq agent-shell-pi-environment
      '("PI_PROVIDER=llama.cpp"
        "PI_MODEL=unsloth/Qwen4-35B-A3B-GGUF:Q4_K_M"))
;; + rédéfinir agent-shell-pi-make-agent-config avec :default-model-id
```

⚠️ Le warning `No models available` dans stderr est **inoffensif** — la
session se crée correctement malgré ce message.

📝 Détails complets : `doc-Pi-Go/NOTE-acp-pig.md`.

#### 3. Modèle llama.cpp non chargé (première utilisation)

Si le serveur llama.cpp n'est pas démarré ou le modèle pas chargé :

```bash
pig
# /login llama.cpp → URL: http://192.168.122.1:8001 → API key: "dummy api key" → ESC
# /llama → choisir le modèle → ESC
# /model → sélectionner le modèle chargé → ESC
# ESC pour quitter
```

### Lancer Emacs clawd depuis rootlub

```bash
# Depuis un terminal rootlub (nécessaire après chaque reboot) :
xhost +SI:localuser:clawd
sudo -u clawd DISPLAY=:0 emacs
```

⚠️ Le `xhost` est perdu à chaque reboot. Pas de solution automatique trouvée
(`~/.xprofile` ne fonctionne pas sur LXQt/Openbox).

📝 Détails complets : `doc-Pi-Go/NOTE-acp-pig.md` §6.

### Modèle actuel

```
Provider : llama.cpp
Modèle  : unsloth/Qwen4-35B-A3B-GGUF:Q4_K_M
Base URL : http://192.168.122.1:8001
Clé      : "llama" (placeholder, non vérifiée)
```

## 7. Le cas `pi-searxng` (exemple concret de paquet)

- Installé : `~/.pig/agent/npm/node_modules/pi-searxng/` — voir
  `RAPPORT-PI-SEARXNG.md` dans ce dossier pour le détail des bugs de config
  (port 8080→8888, `formats: json` désactivé = 403, User-Agent non
  configurable, cache `searchId` non persistant).
- Config tiers : `~/.pi/searxng.json` (convention Pi, pas PiG).
- Serveur SearXNG local : `/etc/searxng/settings.yml`, source éditable dans
  `/usr/local/searxng/searxng-src/`, venv `/usr/local/searxng/searx-pyenv`,
  port **8888**, démarré manuellement (`sudo -H -u searxng -i` puis
  `python -m searx.webapp`).