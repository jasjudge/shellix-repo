<p align="center">
<img src=".github/header.jpg" alt="shellix-repo">
</p>

# shellix-repo

An apk package repository of apps for Shellix, the Linux terminal app (Alpine Linux) for iPhone and iPad. The packages
are served from https://jasjudge.github.io/shellix-repo, for aarch64 only (what Shellix runs).

## Install

In Shellix, add the repository once:

```sh
wget -qO- https://jasjudge.github.io/shellix-repo/install.sh | sh
```

The script checks that it's running in Shellix, adds the repository's key and address, then runs `apk update`. To
remove the repository again, run it with `sh -s -- --remove` instead of `sh`.

Then install any app with `apk add NAME`, and update them all with `apk upgrade`.

## Apps

| Package | What it is | Source |
| --- | --- | --- |
| `save-garage` | Edit your GTA VI story save on PS5 from an iPhone or iPad. Run `save-garage`. Test build, not tested on a real PS5 yet. | [save-garage-ios](https://github.com/jasjudge/save-garage-ios) |
