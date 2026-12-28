# TODO

Open follow-ups for this repo. Remove an item in the same change that resolves it.

## Open

- [ ] **Re-point `~/.config/nvim` to the dotfiles copy.** It still links to the old standalone clone `~/vim-config/nvim`, not `~/dotfiles/vim-config/nvim`, so Neovim edits in the dotfiles copy don't take effect. First check `~/vim-config` for unpushed commits and stashes, then relink with `./deploy.sh` and retire the old clone. (Found 2026-12-28.)
- [ ] **Test nested submodule provisioning.** Add a case to `test/deploy.sh` with a local repo that holds a submodule inside a submodule. Check that `pv_submodule` initialises the inner one (empty dir → checkout) and keeps local changes in it, as it does for top-level submodules (see commit `7898aba`).
