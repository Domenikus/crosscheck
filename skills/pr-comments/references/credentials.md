# Credentials for the API access path (GitHub, GitLab, other non-Atlassian platforms)

The token goes from where the user keeps it straight into the request. You never see its value.

- **Sources**, in this order: an environment variable that is already set (check only *whether* it is set: `[ -n "${GITHUB_TOKEN:+x}" ] && echo set`), an entry in `~/.netrc` used through `curl --netrc`, or the macOS keychain read inline inside the request: `-H "Authorization: Bearer $(security find-generic-password -s <service> -w)"`.
- Reference the token only inside the request (`"$VAR"`, `--netrc`, `$(security …)`). Never echo it, never `set -x`, never write it into a file, a command's literal text or a reply, and never `cat` `~/.netrc` or other credential files.
- Never ask the user to paste a token into the chat. If nothing is set up, tell them which kind of token the platform needs (see the platform reference) and to put it into their keychain, `~/.netrc` or an environment variable of the shell that starts Claude Code, then try again. Sessions started from an IDE often do not see shell-profile variables; the keychain or `~/.netrc` then work more reliably.
