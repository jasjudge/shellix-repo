#!/bin/sh
# Writes public/index.html, the repository's landing page, listing the packages in public/aarch64/.
set -eu
{
    cat <<'HTML'
<!doctype html>
<html lang="en">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>shellix-repo</title>
<style>
  body { font: 16px/1.5 system-ui, sans-serif; margin: 0 auto; max-width: 40em; padding: 2em 1.2em; }
  pre { background: #f2f2f2; padding: 1em; border-radius: 8px; overflow-x: auto; }
</style>
<h1>shellix-repo</h1>
<p>Apps for Shellix (Alpine Linux on iPhone and iPad). Add this repository once:</p>
<pre>wget -qO- https://jasjudge.github.io/shellix-repo/install.sh | sh</pre>
<p>Then install an app with <code>apk add NAME</code>.</p>
<h2>Apps</h2>
<ul>
HTML
    for f in public/aarch64/*.apk; do basename "$f" .apk; done | sort -u | while read -r pkg; do
        echo "  <li><code>$pkg</code></li>"
    done
    echo '</ul>'
    echo '</html>'
} > public/index.html
