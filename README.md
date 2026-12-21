<p align="center">
<img src=".github/header.jpg" alt="shellix-repo">
</p>

# shellix-repo

An apk package repository of apps for Shellix, the Linux terminal app (Alpine Linux) for iPhone and iPad. The packages
are served from https://shellix-repo.jasjudge.com, for aarch64 only (what Shellix runs).

## Install

In Shellix, add the repository once:

```sh
wget -qO- https://shellix-repo.jasjudge.com/install.sh | sh
```

The script checks that it's running in Shellix, adds the repository's key and address, then runs `apk update`. To
remove the repository again, run it with `sh -s -- --remove` instead of `sh`.

Then install any app with `apk add NAME`, and update them all with `apk upgrade`.

## Apps

| Package | What it is | Source |
| --- | --- | --- |
| `save-garage` | Edit your GTA VI story save on PS5 from an iPhone or iPad. Run `save-garage`. Test build, not tested on a real PS5 yet. | [save-garage-ios](https://github.com/jasjudge/save-garage-ios) |

## Claude Code

[Claude Code](https://claude.com/product/claude-code) isn't in this repository: it's installed from Anthropic's own apk
repository. To add that repository and install the latest version, with bash, git and ripgrep, run this in Shellix:

```sh
wget -qO- https://shellix-repo.jasjudge.com/claude.sh | sh
```

Or open https://shellix-repo.jasjudge.com on the iPhone or iPad and tap Install Claude. Shellix types the command, and you
press Return to run it.

It's a download of about 170 MB and takes up about 340 MB. Run `claude` to start it; you need a Claude account. Update it
with `apk update && apk upgrade claude-code`. To remove Anthropic's repository again, run the script with
`sh -s -- --remove` instead of `sh`. Claude Code stays until you remove it with `apk del claude-code`.
