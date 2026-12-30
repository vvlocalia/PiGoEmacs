# Rapport : utilisation de `pi-searxng` dans PiG — bugs de configuration trouvés et corrections

**Date** : 22 décembre 2026
**Environnement** : VM Lubuntu, hôte PiG (Pi/Go)
**Paquet** : `pi-searxng` v1.0.4 (source : https://github.com/jcha0713/pi-searxng)

---

## 1. Ce qu'est le paquet et comment il se charge

- Installé via `pig install npm:pi-searxng`, tracé dans `~/.pig/agent/settings.json` :
  ```json
  { "packages": ["npm:pi-searxng"] }
  ```
- Code installé dans `~/.pig/agent/npm/node_modules/pi-searxng/` (5 fichiers TypeScript, ~12 Ko).
- Le manifeste `package.json` déclare `"pi": { "extensions": ["./index.ts"] }`.
  PiG charge les extensions TypeScript via sa **cellule Node** (process `node-cell.mjs`
  dans `~/.pig/cache/cells/node/…`, vérifié via `ps` pendant la session).
- Dépendances embarquées : `@mozilla/readability` (extraction d'article),
  `linkedom` (parse HTML), `turndown` (HTML → Markdown).

### Les 3 outils enregistrés (`index.ts`)

| Outil | Paramètres | Comportement |
|---|---|---|
| `web_search` | `query` (requis), `limit` (opt., défaut 10) | `GET {searxngUrl}/search?q=…&format=json&safesearch=0`, résultats mis en cache sous un `searchId` généré |
| `fetch_content` | `url` (requis) | Pages normales → Readability + Turndown → Markdown (tronqué à 30 000 caractères, 5 Mo max). **URLs github.com → `git clone --depth 1`** dans un répertoire temporaire, renvoie la liste des fichiers |
| `get_search_results` | `searchId` (requis) | Relit les résultats d'un `web_search` précédent depuis le cache mémoire |

---

## 2. Bug n° 1 — Mauvais port par défaut (corrigé)

**Symptôme** : toute recherche échouerait (connexion refusée).

**Cause** : `config.ts` utilise `SEARXNG_URL` ou le défaut `http://localhost:8080`,
mais cette instance SearXNG écoute sur le **port 8888**
(`server.port: 8888` dans `/etc/searxng/settings.yml`, confirmé par `ss -tlnp`).

**Correction appliquée** : création de `~/.pi/searxng.json`
(le dossier `~/.pi` n'existait pas, créé avec `mkdir -p`) :

```json
{
  "searxngUrl": "http://localhost:8888"
}
```

Bonne nouvelle : `loadConfig()` est rappelé **à chaque appel** de `search()` —
pas de redémarrage de PiG nécessaire pour ce changement.

## 3. Bug n° 2 — Format JSON désactivé côté serveur (403)

**Symptôme** : `GET /search?q=test&format=json` renvoyait **403 Forbidden**
(tested with curl, avant même toute correction du paquet).

**Causes** (deux, dans `/etc/searxng/settings.yml`) :

1. `search.formats: [html]` — `searx/webapp.py:655` fait `flask.abort(403)`
   quand le format demandé n'est pas dans la liste autorisée. Or le paquet
   exige `format=json`.
2. `server.limiter: true` — la bot-detection de SearXNG bloque
   vraisemblablement le `User-Agent: pi-searxng/1.0` que le paquet envoie
   en dur (voir bug n° 3).

**Correction** : éditée par l'utilisateur (`formats: [html, json]`), puis
redémarrage du serveur SearXNG (`python -m searx.webapp`, tournant sous
l'utilisateur `searxng`). Si un 403 persiste après redémarrage, mettre
`limiter: false` (instance auto-hébergée mono-utilisateur).

## 4. Bug n° 3 (latent, non corrigé) — User-Agent non configurable

`searxng.ts` envoie en dur `"User-Agent": "pi-searxng/1.0"` ; il n'existe
**aucun moyen de le surcharger** via la config. À l'inverse, `extract.ts`
(`fetch_content`) utilise un UA navigateur (`Mozilla/5.0 …`), donc le
fetching de pages est plus robuste que la recherche.

**Contournement actuel** : `limiter: false` côté SearXNG.
**Correctif propre** : patcher `searxng.ts` ou faire un fork ; à faire si le
limiter doit rester actif.

## 5. Points de comportement notés (pas des bugs, mais à savoir)

- **Cache mémoire uniquement** : `searchCache` est un `Map` au niveau module.
  Sous PiG (divergence D70), chaque remplacement de session (`/new`, `/resume`,
  `/fork`…) redémarre les extensions dans des processus frais → les
  `searchId` **ne survivent pas** à un changement de session ni à `/reload`.
- **GitHub = clone automatique** : `fetch_content` sur une URL github.com
  clone le dépôt entier (jusqu'à 100 Mo, 100 fichiers listés) au lieu de
  lire la page. Utile, mais à savoir avant de coller une URL GitHub.
- **`safesearch=0` en dur** : la requête ignore la `safe_search: 2` du
  settings SearXNG.
- **Pas de retry ni de backoff** : une seule tentative par requête ; en cas
  de limit-rate côté serveur, l'erreur remonte telle quelle.
- **Troncature** : snippets de recherche limités à 200 caractères dans
  l'affichage ; contenu de page à 30 000 caractères.

## 6. Test de validation réussi

Recherche de magasins de jeux vidéo à Lyon (2 requêtes SearXNG, ~7 pages
consultées via `fetch_content`) : résultats exploitables, aucun 403 après
corrections. Le flux complet `web_search` → sélection → `fetch_content`
fonctionne.

---

## 7. Démarrer le service SearXNG (activation manuelle)

Le service SearXNG n'est **pas** démarré automatiquement au boot. Pour
l'activer, dans un terminal :

```bash
# 1. Passer en utilisateur searxng
sudo -H -u searxng -i

# 2. Dans le même terminal, lancer le serveur web SearXNG
cd /usr/local/searxng/searxng-src && \
  SEARXNG_SETTINGS_PATH="/etc/searxng/settings.yml" python -m searx.webapp
```

Le serveur écoute alors sur `http://localhost:8888` (port défini dans
`/etc/searxng/settings.yml`). L'extension `pi-vvsearxng` (chargée via
`~/.pig/agent/settings.json`) s'y connecte pour ses outils `web_search`,
`fetch_content` et `get_search_results` — sans service actif, ces outils
répondent « fetch failed ».

### Activation des outils (`defaultActive: false`)

Les trois outils sont enregistrés **inactifs** (`defaultActive: false`) par conception.

**Code** (`index.ts`) :

```typescript
const SEARXNG_TOOLS = ["web_search", "fetch_content", "get_search_results"];

export default function (pi: ExtensionAPI) {
  // --- Toggle commands (user-only, not callable by the model) ---

  pi.registerCommand("searxng-on", {
    description: "Enable searxng web search tools for this session",
    handler: async (_args, ctx) => {
      const active = pi.getActiveTools();
      const toAdd = SEARXNG_TOOLS.filter(t => !active.includes(t));
      if (toAdd.length > 0) {
        pi.setActiveTools([...active, ...toAdd]);
      }
      ctx.ui.notify("Searxng tools enabled: " + SEARXNG_TOOLS.join(", "), "info");
    },
  });

  pi.registerCommand("searxng-off", {
    description: "Disable searxng web search tools for this session",
    handler: async (_args, ctx) => {
      const active = pi.getActiveTools();
      const filtered = active.filter(t => !SEARXNG_TOOLS.includes(t));
      pi.setActiveTools(filtered);
      ctx.ui.notify("Searxng tools disabled", "info");
    },
  });

  pi.registerCommand("searxng", {
    description: "Toggle searxng web search tools on/off",
    handler: async (_args, ctx) => {
      const active = pi.getActiveTools();
      const isOn = SEARXNG_TOOLS.some(t => active.includes(t));
      if (isOn) {
        const filtered = active.filter(t => !SEARXNG_TOOLS.includes(t));
        pi.setActiveTools(filtered);
        ctx.ui.notify("Searxng tools disabled", "info");
      } else {
        const toAdd = SEARXNG_TOOLS.filter(t => !active.includes(t));
        pi.setActiveTools([...active, ...toAdd]);
        ctx.ui.notify("Searxng tools enabled: " + SEARXNG_TOOLS.join(", "), "info");
      }
    },
  });

  // --- Tools (registered inactive by default) ---

  pi.registerTool({
    name: "web_search",
    label: "Web Search",
    description: "Search the web using SearXNG",
    defaultActive: false,
    parameters: Type.Object({
      query: Type.String({ description: "Search query" }),
      limit: Type.Optional(Type.Number({ description: "Max results", default: 10 }))
    }),
    async execute(_id, params, signal) {
      // ... calls search() from searxng.ts
    },
    renderCall(args, theme) { /* ... */ },
    renderResult(result, _opts, theme) { /* ... */ }
  });

  pi.registerTool({
    name: "fetch_content",
    label: "Fetch Content",
    description: "Fetch URL content. Automatically clones GitHub repos.",
    defaultActive: false,
    parameters: Type.Object({
      url: Type.String({ description: "URL to fetch" })
    }),
    async execute(_id, params, signal) {
      // ... calls fetchContent() from extract.ts
    },
    renderCall(args, theme) { /* ... */ },
    renderResult(result, _opts, theme) { /* ... */ }
  });

  pi.registerTool({
    name: "get_search_results",
    label: "Get Search Results",
    description: "Retrieve previous search results by ID",
    defaultActive: false,
    parameters: Type.Object({
      searchId: Type.String()
    }),
    async execute(_id, params) {
      // ... retrieves cached search results
    }
  });
}
```

**Note** : les commandes `searxng-on`, `searxng-off` et `searxng` sont **réservées à l'utilisateur** (pas appelables par le modèle).

**Design choice** : nous préférons l'activation **manuelle** dans le TUI de pig
plutôt qu'une activation automatique (via `session_start` ou `defaultActive: true`).

Raisons :
- Sous agent-shell (ACP), une activation en cours de session n'est pas transmise au
  modèle, et l'activation automatique peut causer des blocages (tests du 27 déc. 2026).
- L'activation manuelle dans le TUI donne un contrôle explicite : l'utilisateur sait
  quand les outils réseau sont actifs.
- Le TUI de pig est une solution de repli fiable quand agent-shell/ACP pose problème.

**Procédure d'activation manuelle** :

```bash
sudo su clawd        # passer à l'utilisateur agent (depuis rootlub)
pig                  # lancer le TUI  (cd ~/PiGo/ facultatif)
# puis, dans le TUI :  /searxng-on
```

> **`cd ~/PiGo/` est-il nécessaire ?** Non pour l'activation elle-même :
> l'extension est chargée globalement (via `settings.json`, indépendamment
> du répertoire) et `/searxng-on` agit sur la session courante. Le `cd`
> n'est utile que pour que la session de pig porte le contexte du projet
> PiGo (`AGENTS.md`).

---

## Résumé des chemins

| Élément | Chemin |
|---|---|
| Code du paquet | `~/.pig/agent/npm/node_modules/pi-searxng/` |
| Config du paquet | `~/.pi/searxng.json` |
| Settings PiG | `~/.pig/agent/settings.json` |
| Settings SearXNG | `/etc/searxng/settings.yml` |
| Source SearXNG | `/usr/local/searxng/searxng-src/` (éditable, venv dans `/usr/local/searxng/searx-pyenv`) |
| Logs de crash PiG | `~/.pig/agent/crash-output/`, `~/.pig/agent/exit.log` |