#!/usr/bin/env bash
set -euo pipefail
umask 077

data=/opt/data

# Keep writes to .env atomic and preserve unrelated profile settings.
update_env() (
  file=$1
  filter=$2
  temporary=$(mktemp "${file}.XXXXXX")
  trap 'rm -f "$temporary"' EXIT
  if [[ -f $file ]]; then
    sed "$filter" "$file" > "$temporary"
  fi
  cat >> "$temporary"
  chmod 600 "$temporary"
  mv "$temporary" "$file"
)

: "${LITELLM_API_KEY:?LITELLM_API_KEY is required}"
: "${SEARXNG_URL:?SEARXNG_URL is required}"
: "${API_SERVER_KEY:?API_SERVER_KEY is required}"
: "${FORGEJO_TOKEN:?FORGEJO_TOKEN is required}"

cp /seed/config.yaml "$data/config.yaml"
cp /seed/SOUL.md "$data/SOUL.md"
mkdir -p "$data/workspace"

# The image only autostarts the gateway at boot when the last recorded state was
# `running` (hermes_cli/container_boot.py); a fresh volume has no state and the
# heartbeat probe would never pass. Named profiles fold into this root gateway.
if [[ ! -f $data/gateway_state.json ]]; then
  printf '{"gateway_state": "running", "desired_state": "running"}\n' > "$data/gateway_state.json"
fi

cat > "$data/.hermes-terminal-env.sh" <<'EOT'
# Bash sources this file through BASH_ENV for every Hermes terminal command.
for directory in /opt/data/.local/bin /opt/hermes/.venv/bin /opt/hermes/bin; do
  case ":$PATH:" in
    *":$directory:"*) ;;
    *) PATH="$directory:$PATH" ;;
  esac
done
export PATH
# Repo clones live under the profile workspaces: trust their .mise.toml and keep mise
# warnings off stderr, or every terminal command in a clone starts with `mise WARN ...`.
export MISE_TRUSTED_CONFIG_PATHS=/opt/data/profiles MISE_QUIET=1
if [[ ${_HERMES_MISE_ACTIVATED:-} != 1 ]]; then
  _HERMES_MISE_ACTIVATED=1
  eval "$(mise activate bash)"
fi
EOT
chmod 644 "$data/.hermes-terminal-env.sh"

# git identity + Forgejo credentials for the agent's terminal
cat > "$data/.gitconfig" <<'EOT'
[user]
	name = AI Agent
	email = agent@altena.io
[credential]
	helper = store
[init]
	defaultBranch = main
EOT
printf 'http://agent:%s@forgejo-http.dev.svc.cluster.local:3000\nhttps://agent:%s@git.altena.io\n' "$FORGEJO_TOKEN" "$FORGEJO_TOKEN" > "$data/.git-credentials"
chmod 600 "$data/.git-credentials"

update_env "$data/.env" '/^LITELLM_/d; /^SEARXNG_URL=/d; /^FORGEJO_TOKEN=/d' <<EOT
LITELLM_API_KEY=$LITELLM_API_KEY
SEARXNG_URL=$SEARXNG_URL
FORGEJO_TOKEN=$FORGEJO_TOKEN
EOT

# Role profiles are Hermes profile distributions kept in the repo; reinstall them
# from main on every boot (config/SOUL/skills from Git, memories and sessions kept).
repo=/tmp/homelab
rm -rf "$repo"
git clone --quiet --depth 1 http://forgejo-http.dev.svc.cluster.local:3000/dave/homelab.git "$repo"
dists=$repo/kubernetes/apps/ai/hermes/app/resources/profiles
export HOME=$data PATH=/opt/hermes/.venv/bin:/opt/hermes/bin:$PATH
for dist in "$dists"/*/; do
  name=$(basename "$dist")
  if [[ $name == gitops-engineer ]]; then
    # the repo's own agent skills (add-app, ...) travel with the GitOps profile
    cp -r "$repo"/.agents/skills/. "$dist/skills/"
  fi
  hermes profile install "$dist" --name "$name" --force --yes >/dev/null
  echo "profile $name installed from git"
done
# Tools the agent needs for its own PRs, pinned to the repo's .mise.toml (flate = the CI diff check).
export MISE_CACHE_DIR=$data/.cache/mise MISE_CONFIG_DIR=$data/.config/mise \
  MISE_DATA_DIR=$data/.local/share/mise MISE_STATE_DIR=$data/.local/state/mise MISE_YES=1
flate_version=$(sed -n 's/^"github:home-operations\/flate" = "\(.*\)"$/\1/p' "$repo/.mise.toml")
# mise dropped the ubi backend; a leftover ubi entry makes every `mise activate` print a
# warning into the agent's terminal output, which breaks write_file's sha256 check.
if [[ -f $MISE_CONFIG_DIR/config.toml ]]; then
  sed -i '/^"ubi:/d' "$MISE_CONFIG_DIR/config.toml"
fi
if [[ -n $flate_version ]]; then
  /opt/mise/mise use --global "github:home-operations/flate@$flate_version" >/dev/null && echo "flate $flate_version via mise"
fi
rm -rf "$repo"

for profile in "$data"/profiles/*; do
  [[ -d $profile ]] || continue
  # terminal HOME of a named profile is <profile>/home (terminal.home_mode auto), so git
  # must find its identity and Forgejo credentials there, not only in $data
  mkdir -p "$profile/home"
  cp "$data/.gitconfig" "$profile/home/.gitconfig"
  cp "$data/.git-credentials" "$profile/home/.git-credentials"
  update_env "$profile/.env" '/^LITELLM_API_KEY=/d; /^API_SERVER_KEY=/d; /^SEARXNG_URL=/d; /^HERMES_WEBUI_GATEWAY_BASE_URL=/d' <<EOT
LITELLM_API_KEY=$LITELLM_API_KEY
API_SERVER_KEY=$API_SERVER_KEY
SEARXNG_URL=$SEARXNG_URL
EOT
done

# Telegram is the push + chat channel of the fitness-coach profile only. Under
# gateway.multiplex_profiles each profile's adapter reads its own .env, so the bot
# lands on that profile and nowhere else. ALLOWED_USERS keeps the bot private;
# HOME_CHANNEL is where cron jobs with `deliver: telegram` post.
fitness=$data/profiles/fitness-coach
if [[ -d $fitness && -n ${FITNESS_TELEGRAM_BOT_TOKEN:-} && -n ${FITNESS_TELEGRAM_USER_ID:-} ]]; then
  update_env "$fitness/.env" '/^TELEGRAM_BOT_TOKEN=/d; /^TELEGRAM_ALLOWED_USERS=/d; /^TELEGRAM_HOME_CHANNEL=/d' <<EOT
TELEGRAM_BOT_TOKEN=$FITNESS_TELEGRAM_BOT_TOKEN
TELEGRAM_ALLOWED_USERS=$FITNESS_TELEGRAM_USER_ID
TELEGRAM_HOME_CHANNEL=$FITNESS_TELEGRAM_USER_ID
EOT
  echo "telegram configured for fitness-coach"
fi

fleur=$data/profiles/fleurnicke
if [[ -d $fleur ]]; then
  update_env "$fleur/.env" '/^WP_/d; /^MATOMO_/d; /^PUSHOVER_/d' <<EOT
WP_USER=fleurnicke-agent
WP_APP_PASSWORD=${FLEUR_WP_APP_PASSWORD:-}
WP_LIVE_URL=https://fleurnicke.nl
WP_STAGING_URL=https://staging.fleurnicke.nl
MATOMO_URL=https://analytics.fleurnicke.nl
MATOMO_SITE_ID=1
MATOMO_TOKEN=${FLEUR_MATOMO_TOKEN:-}
PUSHOVER_TOKEN=${FLEUR_PUSHOVER_TOKEN:-}
PUSHOVER_USER_KEY=${FLEUR_PUSHOVER_USER_KEY:-}
EOT
  update_env "$fleur/.env" '/^TELEGRAM_BOT_TOKEN=/d; /^TELEGRAM_ALLOWED_USERS=/d; /^TELEGRAM_HOME_CHANNEL=/d' </dev/null
  if [[ -n ${FLEUR_TELEGRAM_BOT_TOKEN:-} && $FLEUR_TELEGRAM_BOT_TOKEN != PLAATS-HIER && -n ${FLEUR_TELEGRAM_USER_ID:-} && $FLEUR_TELEGRAM_USER_ID != PLAATS-HIER ]]; then
    update_env "$fleur/.env" '/^TELEGRAM_BOT_TOKEN=/d; /^TELEGRAM_ALLOWED_USERS=/d; /^TELEGRAM_HOME_CHANNEL=/d' <<EOT
TELEGRAM_BOT_TOKEN=$FLEUR_TELEGRAM_BOT_TOKEN
TELEGRAM_ALLOWED_USERS=$FLEUR_TELEGRAM_USER_ID
TELEGRAM_HOME_CHANNEL=$FLEUR_TELEGRAM_USER_ID
EOT
    echo "telegram configured for fleurnicke"
  fi
fi

mkdir -p "$data/.local/bin"
ln -sfn /opt/mise/mise "$data/.local/bin/mise"
