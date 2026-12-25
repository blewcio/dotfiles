# GitHub SSH Keys (Personal & Work Separation)

Guide for creating separate OpenSSH keys for personal and work GitHub access on macOS and routing repositories via `~/.ssh/config` host aliases.

## 1. Create OpenSSH Keys

Generate two Ed25519 keys (macOS `ssh-keygen` writes OpenSSH format by default):

```sh
ssh-keygen -t ed25519 -C "<personal-email>" -f ~/.ssh/id_ed25519_personal
ssh-keygen -t ed25519 -C "<work-email>" -f ~/.ssh/id_ed25519_work
```

*(If an organization policy requires RSA in OpenSSH format: `ssh-keygen -t rsa -b 4096 -C "<work-email>" -f ~/.ssh/id_rsa_work`.)*

## 2. Add Keys to macOS Keychain

```sh
ssh-add --apple-use-keychain ~/.ssh/id_ed25519_personal
ssh-add --apple-use-keychain ~/.ssh/id_ed25519_work
```

## 3. Add Public Keys to GitHub

Copy the **`.pub`** file (not the private key) and add it under **GitHub → Settings → SSH and GPG keys**:

```sh
pbcopy < ~/.ssh/id_ed25519_personal.pub
pbcopy < ~/.ssh/id_ed25519_work.pub
```

- A valid OpenSSH public key is a single line starting with `ssh-ed25519 ` (or `ssh-rsa `).
- For SAML SSO organizations, click **Configure SSO → Authorize** on the work key after adding it.

## 4. Configure `~/.ssh/config` Host Aliases

```sshconfig
Host github-personal
  HostName github.com
  User git
  IdentityFile ~/.ssh/id_ed25519_personal
  IdentitiesOnly yes
  UseKeychain yes
  AddKeysToAgent yes

Host github-work
  HostName github.com
  User git
  IdentityFile ~/.ssh/id_ed25519_work
  IdentitiesOnly yes
  UseKeychain yes
  AddKeysToAgent yes
```

Test both aliases:

```sh
ssh -T git@github-personal
ssh -T git@github-work
```

## 5. Use in Repositories

Use the host alias instead of `github.com` in remote URLs:

```sh
# Clone with an alias
git clone git@github-work:<org>/<repo>.git
git clone git@github-personal:<user>/<repo>.git

# Update an existing repo's origin
git remote set-url origin git@github-work:<org>/<repo>.git
git remote set-url origin git@github-personal:<user>/<repo>.git
```

For shallow pulls/clones (last 2 commits):

```sh
git pull --depth=2 origin main
git clone --depth=2 git@github-work:<org>/<repo>.git
```
