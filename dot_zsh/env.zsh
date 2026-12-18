# Add custom ENV values here to export

# Kubernetes 
export do="--dry-run=client -o yaml"  # ${=do}

# venv (géré par prompt agnoster)
export VIRTUAL_ENV_DISABLE_PROMPT=1

# devbox (géré par prompt agnoster)
export DEVBOX_NO_PROMPT=true

# WSL GPU (librocdxg)
export HSA_ENABLE_DXG_DETECTION=1

# Revyl CLI : télémétrie d'usage coupée (lue par internal/analytics de revyl-cli)
export REVYL_TELEMETRY_DISABLED=1
# e2e (runner de tests mobile) : télémétrie d'usage coupée
export E2E_TELEMETRY_DISABLED=1
# worktree-env : IP LAN du poste que joignent l'iPhone et les tunnels Revyl (WSL en networkingMode=mirrored la voit en propre)
export WT_HOST_IP=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<NF;i++) if($i=="src"){print $(i+1);exit}}')

# Jetons de CLI d'agents, lus depuis ~/.config/brain-private (hors repos)
[ -r ~/.config/brain-private/notion-token ] && export NOTION_API_TOKEN="$(<~/.config/brain-private/notion-token)"

# Surcharges locales (non versionnées)
[[ -r ~/.zsh/env.local.zsh ]] && source ~/.zsh/env.local.zsh
