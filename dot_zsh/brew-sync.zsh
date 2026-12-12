# brew install/uninstall tient le Brewfile du dépôt wsl ($WSL_REPO, ~/wsl par défaut) à jour, le commite et le pousse.
# Le code retour est toujours celui de brew ; un échec de synchronisation n'avertit que sur stderr.

brew() {
  case "$1" in
    install | uninstall | remove | rm) ;;
    *) command brew "$@"; return ;;
  esac

  local action=$1 rc arg kind=formula
  local -a names
  shift
  command brew "$action" "$@"
  rc=$?
  (( rc == 0 )) || return $rc

  for arg in "$@"; do
    case $arg in
      --cask | --casks) kind=cask ;;
      -*) ;;
      *) names+=("$arg") ;;
    esac
  done
  (( ${#names} )) && _brew_sync "$action" "$kind" "${names[@]}"
  return $rc
}

_brew_sync() { # <install|uninstall|remove|rm> <formula|cask> <nom...>
  emulate -L zsh
  local action=$1 kind=$2 name tap before entry_kind=brew
  local repo=${WSL_REPO:-$HOME/wsl}
  local brewfile=$repo/Brewfile
  shift 2
  [[ $kind == cask ]] && entry_kind=cask

  if [[ ! -f $brewfile ]] || ! git -C "$repo" rev-parse --git-dir >/dev/null 2>&1; then
    print -u2 "brew-sync: $brewfile introuvable ou hors dépôt git, Brewfile non mis à jour"
    return 1
  fi
  if ! git -C "$repo" var GIT_COMMITTER_IDENT >/dev/null 2>&1; then
    print -u2 "brew-sync: user.email manque dans $repo, Brewfile non mis à jour ; pose l'identité : git -C $repo config user.email <email>"
    return 1
  fi
  before=$(<"$brewfile")

  if [[ $action == install ]]; then
    for name in "$@"; do
      command grep -Fq "$entry_kind \"$name\"" "$brewfile" && continue
      if [[ $name == */*/* ]]; then
        tap=${name%/*}
        command grep -Fq "tap \"$tap\"" "$brewfile" || command brew bundle add --tap --file="$brewfile" "$tap" >/dev/null
      fi
      command brew bundle add "--$kind" --no-describe --file="$brewfile" "$name" >/dev/null || {
        print -u2 "brew-sync: ajout de $name au Brewfile échoué"
        continue
      }
      # Une formule ou un cask d'un tap tiers doit être approuvé à l'installation du Brewfile sur un autre poste.
      if [[ $name == */*/* ]]; then
        command awk -v line="$entry_kind \"$name\"" '$0 == line { $0 = $0 ", trusted: true" } { print }' "$brewfile" >"$brewfile.tmp" &&
          command mv "$brewfile.tmp" "$brewfile"
      fi
    done
  else
    command brew bundle remove "--$kind" --file="$brewfile" "$@" >/dev/null ||
      print -u2 "brew-sync: retrait de $* du Brewfile échoué"
  fi

  [[ $before == "$(<"$brewfile")" ]] && return 0

  local verb=ajoute
  [[ $action != install ]] && verb=retire
  git -C "$repo" commit -q -m "brew: $verb $*" -- Brewfile || {
    print -u2 "brew-sync: commit du Brewfile échoué dans $repo"
    return 1
  }
  GIT_TERMINAL_PROMPT=0 git -C "$repo" push -q ||
    print -u2 "brew-sync: push échoué, le commit reste local dans $repo"
  return 0
}
