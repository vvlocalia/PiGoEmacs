# PiGoEmacs
An attempt to use Emacs + Pi via agent-shell 


<img src="screenshots/pigo-emacs-markdown-and-startscreen.png" alt="Emacs with agent-shell: markdown view and start screen" width="800">

*Emacs with agent-shell: markdown view and start screen*

<img src="screenshots/pigo-emacs-vertico-git.png" alt="Emacs with vertico completion and git integration" width="800">

*Emacs with vertico completion and git integration*

All screenshots in full size : [screenshots/](screenshots/) (or click on images above)

# Foreword

This document is intended for non-developers who wish to experiment with a local AI agent, whether for the purpose of utilising a personal assistant, gaining an understanding of the principles, or achieving independence from GAFAM and other platforms. Instead of being imposed proprietary tools by employers who want to replace us, let's build our own tools.
  
Open-weights models have made huge progress since 2026, so you can now run the equivalent of 2025 GPT (1) on your own computer. However, you will be able to achieve much more than GPT, since you can use the local agents offline, feed them with as many personal documents and data as you like, and use less electricity.

The minimal requirements for local usage are: An 8 GB graphics card or a recent Apple Silicon processor. If you do not have this, you can also select an online inference provider (2).

We would like to thank [@SophieBosio](https://github.com/SophieBosio) for her help with learning Emacs, and [@iMilnb](https://github.com/iMilnb/), whose work on the SmolBsd/SmolClaw project (4) enabled us to test agentic AI on local models. Our current setup with Emacs Agent Shell was also inspired by a post by Philippe Charrière (5).

1. https://bsky.app/profile/gaelvaroquaux.bsky.social/post/3n5qpw2wwls2g
2. https://www.ovhcloud.com/en/public-cloud/ai-endpoints
3. https://github.com/SophieBosio/.emacs.d
4. https://github.com/NetBSDfr/smolBSD/tree/main/service/clawd
5. https://k33g.org/p/20261004-acp-sbx-docker-agent

For a quick-start checklist (what to do after each reboot), see [QUICKSTART.md](QUICKSTART.md).

# 1. Introduction to local AI agent

## What is an agent?

An agent is a model (LLM) capable of *utilizing other software tools and operating within your filesystem*, which distinguishes it from a traditional chatbot. Additionally, the agent operates independently: it can break a task into multiple steps and issue new instructions to itself: it's called the *agentic loop*. This means you don't need to chat and interact constantly: you can simply write a roadmap and supervise the progress.

To employ a model as an agent, a *harness* is required. Numerous harnesses exist, with "Claude code" being the most well-known. This document specifically addresses Pi dev, an open-source, lightweight harness adapted to "small" LLMs that can be executed on your PC or Mac, provided you have a graphics card (GPU) or silicon chip.

A harness can be used with either distant or local models, provided your computer has sufficient memory and processing power.

## Why should I use local agent?

- *Energy saving*: AI platforms run huge models. A 24 G GPU uses ~400 W at peak on your computer, and you can set a limit to preserve its lifetime. A 8 GB GPU needs only 50 W.
- *Privacy*: All your documents and personal information stay on your device. Once you have installed the model, you can work offline or control access to the web.
- *Independent of platforms*: No subscription, unlimited tokens, model choice, etc.
- *Reproducibility*: all the prompts you use will produce the same results, provided you maintain a consistent setup. This makes the models more predictable.

## Proposed setup 

We recommend installing an inference engine first, which provides a chatbot, and then using the chatbot to access the model's assistance for the rest of the setup. 

The present document covers a setup based on Open Source software and Open Weights models :

- A *lightweight VM* (virtual machine) on the Lubuntu operating system (OS). This ensures security by isolating the agent from your host system (the agent cannot damage or access your computer filesystem, only the files in the VM). 
- *Qwen 4* model. See also: InternScience/Sage-A1.5 (based on Qwen 3.6 and very fast), thinkingmachines/Inkling-2-Mini, or ornith-ai/Ornith-1.5-9B-GGUF for simple tasks).
- The *Emacs* editor with the agent-shell extension.
- *Pig* harness (Pi in the Go language).

*Limitations*: The setup has only been tested on Linux hosts with an Nvidia GPU (on three different computers with 8 GB, 16 GB and 24 GB of VRAM). On the 16 GB device, the Qwen 4 model in the Llama.cpp engine achieves an average of 40 tokens per second, and 110 tokens per second on the RTX 3090 with 24 GB of VRAM (98k context, KV cache Q4_0). 

If you have *limited computing resources*, you can start with the Ornith 1.5 9B model, which fits on 8 GB VRAM. Then, try using Strata or tweaking the Llama parameters (see the tips below).

# 2. GPU & Inference engines (llama.cpp, strata, liteRT-LM)

In order to run a local LLM on your computer, you will require an *inference engine* and a *quantised model* (compressed), which can be downloaded from Huggingface.

Ollama is one of the most well-known inference engines, but it doesn't offer options to optimise loading and memory usage. It's based on llama.cpp, which you can easily install via *Unsloth*, or build from source if necessary.

If you have limited resources, you could try *Strata* or Google's LiteRT-LM. Strata is a new technology (2026) that uses system RAM, and is easier to install than LiteRT-LM. 

In any case, for decent speed with Qwen 4 you will need a minimum of 8 GB of GPU VRAM and 32 GB of system RAM, or a recent Apple Silicon processor (not tested this, but I think the minimum memory requirement is 32 GB if you are running other applications in the same session).

If you need to troubleshoot your installation, you can create a free Stackoverflow account and use the AI assistant. Provided your GPU is detected, the rest is straightforward (the easiest approach is to install Unsloth via AppImage and use the desktop app to chat and receive assistance).

To load Qwen 4 in Strata, you will need 12 GB VRAM. If you only have 8 GB, you can try using llama.cpp and changing the parameters: see https://www.artificialignorance.net/run-qwen4-35b-a3b-8gb-12gb-16gb-gpu. 

## 2.1. Unsloth

Download AppImage file here : https://unsloth.ai/docs/get-started/install.

Then you can use the desktop app to download a model (try ornith 1.5 9B, small enough for a test with limited GPU and useful for simple tasks). You just have to click on "select model" in the chat bar and you can search unsloth models. 

When you run it from terminal, observe the terminal output: it shows useful information, such as the location of the llama.cpp instance and the default parameters used to load the model. If you want to increase generation speed, you can try to modify the parameters (see below).

On our Linux Mint install the path is ```~/.unsloth/llama.cpp/llama-server```: you can run the server in command line and use it as a router (necessary for Pi, and allows to load/unload different models easily).


## 2.2. llama.cpp parameters

N.B.: we assume you have already installed llama.cpp via Unsloth or built from source


### 2.2.1. set llama-server path

If using unsloth : ```~/.unsloth/llama.cpp/llama-server```.
We recommend adding ```export $LLAMA_SERVER=~/.unsloth/llama.cpp/llama-server``` to your ```~/.bashrc``` file.

```
nano ~/.bashrc

# add this line in the end
export $LLAMA_SERVER=~/.unsloth/llama.cpp/llama-server

# save and exit (ctrl+O then ctrl+X), then apply modifications for your shell
source ~/.bashrc

# check
echo $LLAMA_SERVER
```

### 2.2.2. llama.cpp options

Depending on your use case, you might want to prioritize speed or quality. If you need to spare VRAM in order to fit the model on your GPU, you will have to reduce context or compress kv cache. It results in quality loss. But since all the model is on VRAM, speed increases.

We recommend using MOE models (mixture of experts architecture) since it allows to load only parts of the model in VRAM. With a MOE architecture (opposed to 'dense' model) you can offload experts to CPU.

For instance, here is one setup for Qwen 4 (MOE) on Nvidia RTX 3090 24GB that leaves ~2 GB free. 

```
$LLAMA_SERVER \
  --no-models-autoload \
  --jinja \
  --load-mode mmap \
  --lazy-mode off \
  -ot per_layer_token_embd=CPU \
  --n-cpu-moe 2 \
  --no-mmproj \
  -np 1 \
  --host 127.0.0.1  \
  --port 8001 \
  -fa on \
  --ctx-size $((4096*24)) \
  --cache-type-k q4_0 \
  --cache-type-v q4_0 \
  --cache-reuse 1 \
  --ubatch-size 2048 \
  --reasoning-budget 2048 \
  -ngl 999 ;               

}
```


#### MOE-specific parameters (ignored on dense models)
- --n-cpu-moe : number of experts to load on CPU (MOE only)
- -ot per_layer_token_embd=CPU : override-tensor and keep ngram table on disk (may cause issues on non-MOE models if tensor doesn't exist)

#### General optimization parameters (work on any model)
- --load-mode mmap : memory mapping to read only the rows you need in Engram table
- --lazy-mode : read Engram rows on demand 


#### Context, cache compression...
- --ctx-size : size of the prompt context
- --no-mmproj : do not load vision layers (multimodal models)
- --cache-type-k and --cache-type-v : cache compression (set to q8_0 for better quality)
- --cache-reuse 1 : min chunk size to attempt reusing from the cache via KV shifting
- --ubatch-size : larger ubatch increases speed for "prefill" (prompt pre-processing)

#### Other
- --no-models-autoload : necessary to load/unload a model from Pi or Pig (router mode)
- --jinja : template for requests : necessary to call tools
- -np : number of parallel requests
- -fa : flash attention (maybe useless for recent builds or models)


Useful references

- https://www.artificialignorance.net/run-qwen4-35b-a3b-8gb-12gb-16gb-gpu/
- https://lowvramlab.com/notes/qwen4-35b-a3b-8gb-vram-guide
- https://openclawdc.com/blog/llama-cpp-moe-cache-explained/
- https://unsloth.ai/docs/models/deepseek-v4.1-flash


### 2.2.3. if you want to compile from source

With Nvidia you will need to install ```nvcc``` compiler first and provide the path before trying to build, otherwise the compiled server won't use GPU (only CPU). If you want to be able to download models from llama, you need also openssl (to connect to https huggingface repos). References below.

```
export CUDA_HOME=/usr/local/cuda-13.2
export PATH=${CUDA_HOME}/bin:${PATH}
export LD_LIBRARY_PATH=${CUDA_HOME}/lib64:${LD_LIBRARY_PATH:-}
export CUDACXX=/usr/local/cuda-13.2/bin/nvcc

mkdir my-llama && cd my-llama
git clone https://github.com/ggml-org/llama.cpp.git
cmake llama.cpp -B llama.cpp/build -DLLAMA_OPENSSL=ON -DBUILD_SHARED_LIBS=OFF -DGGML_CUDA=ON 
cmake --build  llama.cpp/build --config Release -j # -j allows to use all cores of your CPU
```


Useful links :

- https://linuxcapable.com/how-to-install-cuda-on-ubuntu-linux/
- https://www.baeldung.com/linux/ubuntu-gpu-cuda
- https://docs.nvidia.com/cuda/cuda-installation-guide-linux/index.html
- https://docs.nvidia.com/cuda/cuda-compiler-driver-nvcc/#nvcc-environment-variables




## 2.3. Strata

Installation is easy. Strata also provides a chatbot interface.

https://huggingface.co/strata-engine/Qwen4-35B-A3B-Strata

## 2.4. Google LiteRT-LM 
### 2.4.1. Description

"LiteRT-LM is Google's production-ready orchestration layer to run LLMs with LiteRT, engineered for high-performance, cross-platform execution."
Reference : https://github.com/google-ai-edge/LiteRT-LM/tree/main

### 2.4.2. Usage

Install uv (python package manager) : https://docs.astral.sh/uv/getting-started/installation/#standalone-installer 

uv tool install litert-lm-nightly
litert-lm run --from-huggingface-repo=litert-community/Qwen4-35B-A3B   qwen4-35b-a3b-q3.litertlm --backend=gpu 

There's an option to use nvidia rtx (npu) but on my RTX 3090 it was slower than the "--backend=gpu" option.

uv tool uninstall litert-lm-nightly --with ai-edge-litert-sdk-nvidia-nightly
litert-lm run --from-huggingface-repo=litert-community/Qwen4-35B-A3B   qwen4-35b-a3b-q3.litertlm --backend=npu

Model is stored here
~/.litert-lm/cache/huggingface/litert-community/Qwen4-35B-A3B/ 








## 2.5. Preserve GPU (swap + temperature)

You can limit the power usage of your graphics card to extend its lifetime.
This results in a loss of speed: for example, with the RTX 3090 at its maximum power (the default setting), the generation rate is around 160 tokens per second with the Sage 1.5 model, the q4_0 cache and a 98k context. At 300 W, generation is around 140 tokens per second, and at 200 W, it is around 110 tokens per second.

To limit the power to 300 W, simply run the command `sudo nvidia-smi -pl 300` (this setting will not be persistent after rebooting).

```
# Script to monitor GPU temperature and swap

#!/bin/bash
LOG=llama_gpu_health.log
WARN=llama_gpu_warnings.log
printf "Date\tTime\tTemp(°C)\tPower(W)\tVRAM(GB)\tSwap(GB)\n" > $LOG
printf "Date\tTime\tWarning\n" > $WARN

while true; do
  TEMP=$(nvidia-smi --query-gpu=temperature.gpu --format=csv,noheader,nounits | head -n1)
  POWER=$(nvidia-smi --query-gpu=power.draw --format=csv,noheader,nounits | head -n1)
  VRAM=$(nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits | head -n1)
  SWAP=$(free -g | awk '/^Swap:/ {print $2}')

  TEMP=$(echo "$TEMP" | tr -d '[:space:]')
  POWER=$(echo "$POWER" | tr -d '[:space:]')
  VRAM=$(echo "$VRAM" | tr -d '[:space:]')
  SWAP=$(echo "$SWAP" | tr -d '[:space:]')

  printf "%s\t%s\t%s\t%s\t%s\t%s\n" "$(date)" "$(date +%T)" "$TEMP" "$POWER" "$VRAM" "$SWAP" >> $LOG

  TEMP_INT=$(echo "$TEMP" | awk '{printf "%.0f", $1}')
  VRAM_INT=$(echo "$VRAM" | awk '{printf "%.0f", $1}')
  SWAP_INT=$(echo "$SWAP" | awk '{printf "%.0f", $1}')

  if [ -n "$TEMP_INT" ] && [ "$TEMP_INT" -gt 60 ] 2>/dev/null; then
    printf "%s\t%s\tWarming !! Temp=%s°C\n" "$(date)" "$(date +%T)" "$TEMP_INT" >> $WARN
  fi
  if [ -n "$TEMP_INT" ] && [ "$TEMP_INT" -gt 70 ] 2>/dev/null; then
    printf "%s\t%s\tHot, caution !! Temp=%s°C\n" "$(date)" "$(date +%T)" "$TEMP_INT" >> $WARN
  fi
  if [ -n "$SWAP_INT" ] && [ "$SWAP_INT" -gt 0 ] 2>/dev/null; then
    printf "%s\t%s\tSwap detected, Swap=%s GB\n" "$(date)" "$(date +%T)" "$SWAP_INT" >> $WARN
  fi
  if [ -n "$VRAM_INT" ] && [ "$VRAM_INT" -gt 20 ] 2>/dev/null; then
    printf "%s\t%s\tVRAM HIGH: %s GB\n" "$(date)" "$(date +%T)" "$VRAM_INT" >> $WARN
  fi

  sleep 1
done
```


```
# Script to read the logs easily 

#!/bin/bash
HEALTH_LOG=llama_gpu_health.log
WARN_LOG=llama_gpu_warnings.log

echo "=== Swap detected (Swap>0) ==="
awk -F'\t' '$6 > 0 {print $1, $2, "Swap:", $6, "GB"}' $HEALTH_LOG

echo "=== High Temperature (Temp>70) ==="
awk -F'\t' '$3 > 70 {print $1, $2, "Temp:", $3, "°C"}' $HEALTH_LOG

echo "=== High VRAM (VRAM>20GB) ==="
awk -F'\t' '$5 > 20 {print $1, $2, "VRAM:", $5, "GB"}' $HEALTH_LOG

echo "=== High Power (Power>250W) ==="
awk -F'\t' '$4 > 250 {print $1, $2, "Power:", $4, "W"}' $HEALTH_LOG
```


# 3. VM + Pi + Emacs

The *vm-seed idea*: a reusable VM image that can be instantiated for different
users (`rootlub` = admin, `clawd` = agent sandbox). Each user gets a clean environment
with git-synced projects, while the VM itself (guest) remains isolated from the host.

A privacy-first, offline-capable setup: a local `llama.cpp` server on host does the
inference, the [PiG](https://github.com/) harness talks to it, and Emacs
(through **agent-shell** / ACP) is the single interface.

The split between `rootlub` (admin account) and `clawd` (agent) is deliberate. The user logs in as `rootlub` for the desktop session, but the agent runs in a separate terminal owned by `clawd` (where the user can interact with the agent). The agent has no admin rights and stays isolated in its own window. To allow the agent's Emacs to draw on screen, a one-line `xhost` command is needed once per boot (as `rootlub`).

Emacs strengths : 
- Editor and IDE : copy-paste, search-replace, navigate in file system with hyperlinks
- Project management : org-mode, agenda...
- Self documented + org-mode => ideal for the Karpathy LLM-wiki paradigm
- Literate programming : runnable cells as in jupyter. Describe the logic of code while writing it, vs commenting 
- easily extensible (now : with vibe coding : see the functions added around agent-shell)

**Emacs shell-agent** : makes Emacs even more self-documented (you can ask whatever you want to your model) and also **self-improving**. The agent can help debugging and coding in extentions in elisp (see below the freeze bug and the functionalities added with Qwen 4)   

Key Emacs packages (very fast and intuitive):

- **vertico + orderless + corfu + cape** — completion UI for `M-x`, files, etc. No need to learn tons of shortcuts; consult-ripgrep, deadgrep...
- **perspective** — named workspaces, with a custom ibuffer sidebar.
- **agent-shell** (+ `acp.el`, `shell-maker`) — the ACP agent front-end.

**Important**: the provided files in ./emacs-conf-files/ need to install those  packages. Install should start automatically when you start emacs for the first time, and you will see "contacting elpa" in the minibuffer (mini window at bottom of the frame). You'll have t wait a while and maybe restart. Since you have installed the chatbot, you might find convenient to ask for help to your model model. The installation process should start automatically when you start Emacs for the first time, and you will see 'Contacting ELPA' in the minibuffer (the mini window at the bottom of the frame). You will then need to wait a while and possibly restart. Now that you have installed the chatbot, you may find it helpful to ask your model for assistance. More detailed instructions follow.

---

## 3.1. The setup at a glance

| Piece | Detail |
|---|---|
| **VM** | Lubuntu (X11 / LXQT). No GPU in the VM. |
| **Desktop account** | `rootlub` — owns the X display `:0`. |
| **Agent account** | `clawd` — isolated user that runs Emacs + the agent. |
| **LLM server** | `llama.cpp` on the **host**, `http://192.168.122.1:8001`, model `unsloth/Qwen4-35B-A3B-GGUF:Q4_K_M` (~35 GB, Q4_K_M). RTX 3090 24G: ~85 t/s @ 132k context, ~110 t/s @ 98k. |
| **Harness** | `pig` (PiG), exposed to Emacs via `pig-acp` (Agent Client Protocol). |
| **Editor** | Emacs (minimal-emacs.d). |

### Security model: trust through control

This setup prioritizes *usability and transparency* over heavy isolation:

- **No network by default** — the agent cannot exfiltrate data or pull external code
- **Manual web activation** — SearXNG started on-demand, user controls when web exists  
- **Stateless sessions** — the agent forgets between sessions, cannot plan long-term attacks
- **Full transparency** — every action logged (session JSONL), every change versioned (git)
- **Bounded risk** — VM contains only copies, git provides full recovery

We trust the agent because we can **observe, verify, and revert** — not because we
isolate it from everything. The primary risk is **wasted time**, not security breach.


## 3.2. Installation (short version)

### 3.2.1 VM : Qemu + virtmanager + Lubuntu

Using an agent can cause critical damage to your system or data. It's necessary to run in a docker container or Virtual Machine (VM). Your computer system is called `host` and the VM is `guest`.

In this setup, we have chosen to build a lightweight VM with a desktop environment so that users can easily install software, work on their documents and discover Linux without risking any damage to their computer. If you are using Windows, you could use VirtualBox instead of VirtManager; the process is the same.

In VirtManager, you can easily plug in a USB device to transfer data from the host to the guest. You can also share a folder from your computer's hard drive, but this is a bit more tricky.  


1. Download Lubuntu : https://lubuntu.me/downloads/

2. Tuto about virtmanager (easy) : https://ubuntu.com/server/docs/how-to/virtualisation/virtual-machine-manager/

N.B. : Lubuntu is very light, but LXQT desktop can be a bit difficult to configure (tips for screen resolution etc. to be added).

### 3.2.2 Pi in Go (pig)

Inside the Lubuntu VM. 
Easy.
Once you started your VM in virtmanager, create an account for the agent (clawd)

```
sudo adduser clawd          # create user + home, no admin (sudo) right 
sudo su clawd               # switch to user clawd : without closing session, you become clawd
cd ~ && mkdir PiGo && cd PiGo
curl -fsSL https://pi-in-go.dev/install.sh | sh
```


```
# if you want to give temporarily sudo rights to the agent account (risky but could be necessary for some pi extensions...)
sudo usermod -aG sudo clawd
# remove the rights 
sudo deluser clawd sudo
```

See https://pi-in-go.dev/install/ for more detail.

Do not close terminal where you are logged as clawd. At this point, you can use `pig` with the host's inference engine. In your host, start llama in router mode and note the port (here: 8001 ; see above about inference engines install and config).

In the clawd terminal, just run pig, it will start a session. 
Type : `/login llama.cpp`
Enter http://192.168.122.1:8001 + any password (not necessary), then ESC.

Then `/llama` to select a model in the list, then ESC 
Then `/model` to use the model in your pig session, then ESC

Test : ask the model to write a file in the working directory (~/PiGo).

Note: you can use pig from a terminal, no need of Emacs. 

**If you plan to use Emacs (next section)** : install the ACP bridge `pig-acp`. It is the PiG-side package (`@pi-in-go/pigpen-acp`) that exposes the PiG harness to editors speaking the Agent Client Protocol : Emacs's agent-shell launches it as a subprocess (`~/.local/bin/pig-acp`).

```bash
pig install npm:@pi-in-go/pigpen-acp
pig acp install        # → ~/.local/bin/pig-acp
pig-acp --version      # e.g. "pig-acp 0.2.4 (ACP protocol version 1)"
```

N.B. : `pig install` needs npm — install node via [nvm](https://github.com/nvm-sh/nvm) first (same requirement as for extensions, see §3.2.5 below).

Full setup details (Emacs side included) : [PiGo/doc-Pi-Go/NOTE-pig-emacs.md](PiGo/doc-Pi-Go/NOTE-pig-emacs.md)

### 3.2.3 Emacs + agent-shell (optional but very useful)

In a terminal of your root account, install emacs with `sudo apt install emacs`.

Then in the clawd terminal, create a `/home/clawd/.emacs.d/` directory and copy in it the contents of our `emacs-conf-files` .

This folder in our repo is a customization of *minimal-emacs* distribution by James Cherti (1), largely based on Sophie Bosio's config (2).
It's a very light distribution that makes easy to control package installation & conflicts (vs doom or spacemacs). 

Customisations go in `pre-early-init.el` / `post-init.el` (do not touch `init.el` / `early-init.el`).



2. **Clone the three source repos** into `~/.emacs.d/`:
   ```bash
   cd ~/.emacs.d
   git clone https://github.com/xenodium/acp.el.git acp
   git clone https://github.com/xenodium/shell-maker.git
   git clone https://github.com/xenodium/agent-shell.git
   ```
   
   ⚠️ If you have old ELPA packages installed, remove them to avoid conflicts:
   ```bash
   rm -rf ~/.emacs.d/elpa/agent-shell-* ~/.emacs.d/elpa/acp-* ~/.emacs.d/elpa/shell-maker-*
   rm -f ~/.emacs.d/eln-cache/*/agent-shell-*.eln ~/.emacs.d/eln-cache/*/acp-*.eln
   ```
   
   Then **eager-load** them in your Emacs config (`:ensure nil`). This is needed:
   the agent-shell extension must be loaded from `~/.emacs.d/` to work properly.
   
3. **Native-compile** them — interpreted agent code is the main cause of UI
   freezes under fast token streaming (see §4).


1. https://github.com/jamescherti/minimal-emacs.d
2. https://github.com/SophieBosio/.emacs.d


### 3.2.4 Cross access between the two accounts (optional but very useful)

In order to use the agent while staying in the root session, you can switch users in a terminal (as seen in section about Pi install). This is a bit tedious to run the commands each time and switch users can be a bit confusing. To run emacs as clawd and have a normal window (clickable menus, popup completion etc) you have to set `xhost`. 

The agent runs as `clawd` but the display belongs to `rootlub`. Once per boot,
as `rootlub`:

```
xhost +SI:localuser:clawd
sudo -u clawd DISPLAY=:0 emacs
```

An **autostart helper** (`DEV/vm-seed/xhost-help.sh`, installed as an LXQT
`.desktop`) pops a qterminal that shows these commands, offers to run `xhost`,
and can start Emacs for you.

To install:
```
sudo install -m 0755 DEV/vm-seed/xhost-help.sh /usr/local/bin/xhost-help.sh
sudo install -m 0644 DEV/vm-seed/xhost-help.desktop ~/.config/lxqt/autostart/
```

### 3.2.5 Searxng extension (optional)

#### searxng 

Searxng is a private search engine that you can run on your device. It uses online search engines such as Duckduckgo.

+ Install : https://docs.searxng.org/admin/installation-searxng.html
+ run (stay in same terminal) : 

```
sudo -H -u searxng -i
cd /usr/local/searxng/searxng-src && SEARXNG_SETTINGS_PATH="/etc/searxng/settings.yml" python -m searx.webapp
```

#### pi extension

We use this minimal extension : https://pi.dev/packages/pi-searxng

N.B. : to install extension, you need to install npm 
=> install node via nvm : https://github.com/nvm-sh/nvm 


The original `pi-searxng` extension loads web search tools automatically for each session, which can be risky if you don't want the agent to access the web. We modified it to add **manual activation** via slash commands:

- `/searxng-on` — enable web search tools for this session
- `/searxng-off` — disable web search tools for this session  
- `/searxng` — toggle on/off

The tools are registered with `defaultActive: false`, so they're inactive until you explicitly enable them. This gives you full control over when the agent can access the web.

**Page caching**: When the agent fetches a web page, it's automatically saved to `DEV/tmp/` for later reference. If the same page is fetched again, the cached version is used instead of re-fetching.

**Key implementation detail** (from `index.ts`):
```typescript
// Tools registered inactive by default
pi.registerTool({
  name: "web_search",
  description: "Search the web using SearXNG",
  defaultActive: false,  // ← This makes it inactive until manually enabled
  // ...
});

// Toggle commands (user-only, not callable by the model)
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
```

See `~/PiGo/DEV/pi-vvsearxng/index.ts` for the full implementation. 


### 3.2.6 git / gitea

We use git for version control and a local Gitea server for web-based review. This setup provides:

**Why Gitea?**
- **Web interface** — browser-based review of agent's work, visual history, inline comments
- **Easy access** — no need to remember git commands, just browse
- **Backup** — mirrors the bare repo for redundancy

Git itself provides the core functionality:
- `git log` — see what changed
- `git diff` — review changes
- `git revert` — undo mistakes
- `git checkout` — navigate history

**The sync script** (`DEV/sync-vm-users/git-autosync.sh`):
```
# Commit and push all changes in PiGo and Emacs config
DEV/sync-vm-users/git-autosync.sh "custom message"
```

The script:
- Stages all changes (`git add -A`)
- Commits with your message
- Pushes to `origin` (local bare repo) and `gitea` (if configured)

In Emacs, you can use `C-p g` (`vv-git-save`) which calls this script.

**Gitea setup** (optional): Install Gitea on your host (http://localhost:3000) and configure it as a remote in your PiGo repo. See `DEV/sync-vm-users/gitea-install.sh` for installation.

**Multi-user setup**: The VM can be instantiated for different users:
- `rootlub` — dev account (architecture, iteration)
- `clawd` — agent sandbox (no sudo, does the work autonomously)  
- `rootshare` — release account (generic admin, stable version for others)

**Workflow**:
1. `rootlub` designs architecture
2. `clawd` works autonomously
3. Everything reviewed by root user
4. When stable → lives in `rootshare` 


## 3.3. Emacs agent-shell custom features


### 3.3.1 llama router (load / unload / chat)

Talks to `llama.cpp` directly (bypasses pig):

- `vv-pig-login` (`M-x`) — write / repair the pig `llama.cpp` login.
- `vv-llama-load` (`C-p L`) — load a model into the router.
- `vv-llama-unload` (`C-p u`) — unload a model.



### 3.3.2 Session & model management

- `agent-shell-pi-start-agent` — start, or **pick** a session (lists every
  resumable session, newest first).
- `vv/set-session-model` (`C-p m`) — switch the agent's model, from anywhere.
- `vv-open-transcript` (`C-p t`) — open the session's **full markdown
  transcript** in another window.

### 3.3.3 Start screen & workspaces

- `vv-start-screen` / `vv-pigo-start-buffer` — button-only start screen with a
  key table and doc links.
- `vv-charge-persp` / `vv-charge-persp-ibuff` — perspective + ibuffer sidebar
  setup (deterministic, sequential startup).
- `vv-pigo-dired` (`C-p i`) — dired on the project root.
  
### 3.3.4 Runnable code blocks

- `vv/run-code-block-external` (`C-c C-r`) — run the code block at point in a
  qterminal.

---

### 3.3.5 Git / Gitea

- `vv-git-save` (`C-p g`) — commit **and** push every repo (wraps
  `git-autosync.sh`); mirrored to a local Gitea.

# 4. Conclusion : local AI is sufficient

We demonstrated that **small local models** (35B-3B parameters, Q4_K_M quantization)
are sufficient for real development tasks:

- **Code generation and review** — the agent writes and inspects code in multiple languages
- **Git workflow** — commits, pushes, manages repositories autonomously
- **Documentation** — writes technical docs, updates ROADMAPs
- **Debugging** — traces issues through logs and source code

Or to read emails and documents, search the web and integrate all the material in draft argumentation for juridic procedure. Provide a plan, ask for strategy, the agent will check facts and give references from your sources. Additional information will be provided soon: RAG for documents and Thunderbird skills.

**Privacy + control**: everything runs locally (no cloud APIs), the agent has no
network access by default, and you can inspect every decision in the session logs.

**Usability**: Emacs provides a graphical interface that non-developers can use —
no command-line expertise required for daily operations.

---

## 4.1 Example of solved bug: Emacs freezing under streaming (agent-shell buffer)

Two independent causes, both fixed:

1. **Interpreted agent code** — `agent-shell` / `acp` / `shell-maker` were not
   byte-compiled, so fast token streams hammered the interpreter.
   → **Native-compile** all three.
2. **X selection timeout** — `x-selection-timeout` was `0` and no clipboard
   manager was running, so selection queries blocked the UI.
   → `(setq x-selection-timeout 1000)` + run a clipboard manager (`parcellite`).

---

## 4.2 Examples of generated code to use agent-shell more easily

Main functions:

- `vv-llama-load` / `vv-llama-unload` — load/unload models into the router
- `vv-pig-login` — repair llama.cpp login
- `vv-set-session-model` — switch model mid-session
- `vv-open-transcript` — view full session history
- `vv-run-code-block-external` — run code block in terminal
- `vv-git-save` — commit + push all repos

See [emacs-conf-files/post-init.el](emacs-conf-files/post-init.el) for full implementations.

# 5 Appendix  

## 5.1 PiG side : extended system prompt and json config

`AGENTS.md` — agent instructions, appended to the default system prompt. The full file is at `~/.pig/agent/AGENTS.md`:

```markdown
# AGENTS.md — Agent Instructions

## Context

You are an autonomous agent running in a sandboxed VM.
- **No sudo access** — you cannot modify system files
- **Work autonomously** — but everything is reviewed by root users
- **Local AI** — privacy, offline capability, **limited resources**
  - Models have reduced context windows
  - Avoid deep iteration loops
  - **Ask user before proceeding to next steps**
- **No network without asking** — never use `curl`, python `requests`/HTTP calls,
  or web/search extensions (e.g. searxng) without asking the user first.
  The connection is usually down while the agent runs; the user decides when
  the web is used.

## Workspace

- **Always work in** `/home/clawd/PiGo/`
- **Each project** lives in `DEV/<project-name>/`
- **Documentation** is in `doc-Pi-Go/` (read [README.md](/home/clawd/PiGo/doc-Pi-Go/README.md) first, if needed)
- **Each project** has `ROADMAP.md` and `HISTORY.md`

## Communication

### The `@VV` convention

`# @VV:clawd <remark>` is a **communication marker** (not used in this file):
- Helps distinguish user remarks from agent output
- Puts remarks in the context of the file to improve
- **You must take marked remarks into account** (priority)
- But you can modify other files freely
- Not a git filter — all files are versioned equally
- **Best practice**: use `git diff` to see if user modified data, documentation, or source code

### Writing file paths — CRITICAL SYNTAX

Every path in responses and documentation MUST be a clickable link:

- Project file: relative → `[doc-Pi-Go/README.md](doc-Pi-Go/README.md)`
- Outside project: absolute → `[/home/clawd/.pig/agent/AGENTS.md](/home/clawd/.pig/agent/AGENTS.md)`

**NEVER write `[label](path)` — the label must BE the path.**
**NEVER write a bare path in backticks when a link is expected.**

## Emacs + agent-shell

The user interacts with you via **Emacs agent-shell** (not terminal).
- See [/home/clawd/PiGo/doc-Pi-Go/NOTE-pig-emacs.md](/home/clawd/PiGo/doc-Pi-Go/NOTE-pig-emacs.md) for setup details
- See [/home/clawd/PiGo/DEV/emacs-agent-shell/](/home/clawd/PiGo/DEV/emacs-agent-shell/) for project files
- User can ask to use Emacs in command line (e.g., convert md→org files, see last modified buffers, etc.)

## Git

Commit work with the project script, not manual git commands:
`DEV/sync-vm-users/git-autosync.sh ["message"]` (stages, commits, pushes).
Git is the review/revert infrastructure: `git log`/`git diff` recover
what changed after context loss.

## Key references

- [/home/clawd/PiGo/doc-Pi-Go/README.md](/home/clawd/PiGo/doc-Pi-Go/README.md) — project vision and architecture
- [/home/clawd/PiGo/doc-Pi-Go/NOTE-pig-emacs.md](/home/clawd/PiGo/doc-Pi-Go/NOTE-pig-emacs.md) — Emacs + pig-acp setup
- [/home/clawd/PiGo/doc-Pi-Go/HELP-PIG.md](/home/clawd/PiGo/doc-Pi-Go/HELP-PIG.md) — PiG documentation, extensions, llama.cpp config
```

The agent is informed of the structure and knows the paths immediately. 

`~/.pig/agent/settings.json` (essentials; a real file may also list `packages`):

```json
{
  "defaultProvider": "llama.cpp",
  "defaultModel": "unsloth/Qwen4-35B-A3B-GGUF:Q4_K_M"
}
```

`~/.pig/agent/auth.json` (written by `vv-pig-login`):

```json
{
  "llama.cpp": {
    "type": "api_key",
    "key": "llama",
    "env": { "LLAMA_BASE_URL": "http://192.168.122.1:8001" }
  }
}
```

---

## 5.2 PiGo project structure

```
PiGo/
├── README.md                # this file (main tutorial, moved to DEV/VM-PiGo-release/)
├── AGENT.md.draft           # draft of agent instructions
├── ROADMAP.md               # high-level project roadmap
├── JOB/                     # work-related projects and documents
├── PERSO/                   # personal projects and documents
├── exported-sessions/       # exported session transcripts
├── doc-Pi-Go/               # documentation
│   ├── README.md            # project vision and architecture
│   ├── NOTE-pig-emacs.md    # Emacs + pig-acp setup
│   ├── HELP-PIG.md          # PiG documentation, llama.cpp config
│   └── RAPPORT-PI-SEARXNG.md    # SearXNG setup and manual activation
├── DEV/                     # development projects
│   ├── emacs-agent-shell/   # Emacs integration code
│   ├── mistral/             # mistral-related experiments
│   ├── pi-vvsearxng/        # SearXNG extension for PiG
│   ├── reseau-prive/        # private network experiments
│   ├── sync-vm-users/       # git-based user exchange layer
│   ├── vm-seed/             # VM seed architecture (xhost helper)
│   ├── vvrag/               # RAG on documents + exported emails + thunderbird SQL queries
│   └── VM-PiGo-release/     # release version of this tutorial and related files
└── .agent-shell/            # session transcripts and logs
```

**AGENTS.md** informs the agent of the structure: it knows the paths immediately
and can navigate without asking. Each documentation file contains links with
relative paths (within PiGo) or absolute paths (outside, e.g. `/home/clawd/.emacs.d/`).

---

## 5.3 References

- smolclaw (@imilnb) — GitHub repo, smolBSD: 
- mini-me — Philippe Charrière (k33g): https://mini-me.org/
- Karpathy LLM-wiki — Andrej Karpathy's LLM wiki: 
- agent-shell (+ acp.el, shell-maker) — xenodium: https://github.com/xenodium/agent-shell
- Pig (Pi in Go): https://pi-in-go.dev/
- SearXNG — private metasearch engine: https://github.com/searxng/searxng
- Gitea — Git hosting: https://github.com/go-gitea/gitea 
- minimal-emacs.d — James Cherti: https://github.com/jamescherti/minimal-emacs.d
- tutorial KVM (to add)
- tutorial llama (to add) 
