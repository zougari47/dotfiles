#!/usr/bin/env bash
# Open lazygit on the diff of the checked-out pull request: the same files as
# GitHub's "Files changed" tab, in lazygit's "Diff files" panel.
# Run by prefix G in ~/.tmux.conf, inside the new pane.
#
# lazygit has no flag to start in diffing mode, so this types the keys for it:
# 4 (Commits), W (Diffing menu), "Enter ref to diff", the commit where the
# branch left its base, then enter on the top commit.
# With no pull request for the branch, it opens lazygit as usual.

config="$HOME/.config/lazygit/config.yml,$HOME/.config/lazygit/tmux.yml"

base=$(gh pr view --json baseRefName -q .baseRefName 2>/dev/null)
if [ -n "$base" ]; then
  git fetch -q origin "$base" 2>/dev/null
  fork=$(git merge-base "origin/$base" HEAD 2>/dev/null)
fi

if [ -n "$fork" ] && [ "$fork" != "$(git rev-parse HEAD)" ] && [ -n "$TMUX_PANE" ]; then
  (
    # Wait until lazygit has drawn its panels, for 5 seconds at most.
    for _ in $(seq 50); do
      tmux capture-pane -p -t "$TMUX_PANE" | grep -q 'Commits' && break
      sleep 0.1
    done
    tmux send-keys -t "$TMUX_PANE" 4 W j Enter
    tmux send-keys -t "$TMUX_PANE" -l "$fork"
    tmux send-keys -t "$TMUX_PANE" Enter Enter
  ) &
fi

exec lazygit --use-config-file="$config"
