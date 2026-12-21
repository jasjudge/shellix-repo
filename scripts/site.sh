#!/bin/sh
# Writes public/index.html, the repository's landing page, and public/apps.json (the same list, read by the Apps page
# on shellix.jasjudge.com), and copies its images from site/. Lists the packages built
# in public/aarch64/, with each one's description from its packages/<name>/APKBUILD, 6 to a page, the one whose
# packages/<name>/ changed most recently (by git history) first. An APKBUILD with the line
# "# shellix-repo: not listed" isn't listed.
set -eu

PER_PAGE=6

URL=https://shellix-repo.jasjudge.com
INSTALL="wget -qO- $URL/install.sh | sh"
REMOVE="wget -qO- $URL/install.sh | sh -s -- --remove"
ADD_LINK="shellix://type?command=wget%20-qO-%20https%3A%2F%2Fshellix-repo.jasjudge.com%2Finstall.sh%20%7C%20sh"
# Claude Code comes from Anthropic's own apk repository, which claude.sh adds
CLAUDE="wget -qO- $URL/claude.sh | sh"
CLAUDE_REMOVE="wget -qO- $URL/claude.sh | sh -s -- --remove"
CLAUDE_LINK="shellix://type?command=wget%20-qO-%20https%3A%2F%2Fshellix-repo.jasjudge.com%2Fclaude.sh%20%7C%20sh"

# A command as shown: hyphens never break, lines may break after a slash
show() { printf %s "$1" | sed -e 's/-/\&#8209;/g' -e 's|/|/<wbr>|g' -e 's|/<wbr>/<wbr>|//|g'; }

esc() { sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' -e 's/"/\&quot;/g'; }

# The names of the packages that were built, without their versions, most recently changed first
packages() {
    for f in public/aarch64/*.apk; do
        [ -e "$f" ] || continue
        basename "$f" .apk | sed 's/-[0-9][^-]*-r[0-9]*$//'
    done | sort -u | while read -r name; do
        # packages that aren't apps, like shellix-test, say so in their APKBUILD and stay off the page
        grep -q '^# shellix-repo: not listed' "packages/$name/APKBUILD" 2>/dev/null && continue
        when=$(git log -1 --format=%ct -- "packages/$name" 2>/dev/null || true)
        echo "${when:-0} $name"
    done | sort -k1,1nr -k2,2 | cut -d' ' -f2
}

# One app's row, from its APKBUILD
app() {
    (
        set +eu
        pkgdesc= pkgver= pkgrel= url= srcdir= pkgdir=
        . "packages/$1/APKBUILD" >/dev/null 2>&1
        name=$(printf %s "$1" | esc)
        link=$(printf %s "$1" | sed 's/+/%2B/g')
        desc=$(printf %s "$pkgdesc" | esc)
        src=$(printf %s "$url" | esc)
        if [ -n "$url" ]; then title="<a href=\"$src\">$name</a>"; else title=$name; fi
        cat <<HTML
        <li class="app">
          <div class="app-head">
            <h3>$title</h3><span class="ver">$pkgver-r$pkgrel</span>
            <a class="copy install" href="shellix://type?command=apk%20add%20$link" data-copy="apk add $name" aria-label="Install $name">Install</a>
          </div>
          <p>$desc</p>
        </li>
HTML
    )
}

# The apps, PER_PAGE to a screen, with arrows to the newer and older pages
app_pages() {
    pages=$(( (count + PER_PAGE - 1) / PER_PAGE ))
    i=0
    printf '%s\n' "$pkgs" | while read -r pkg; do
        if [ $((i % PER_PAGE)) = 0 ]; then
            page=$((i / PER_PAGE + 1))
            [ "$page" -gt 1 ] && printf '      </ul>\n    </div>\n  </section>\n'
            [ "$page" = 1 ] && id=apps || id=apps-$page
            prev=; next=
            [ "$page" -gt 1 ] && { [ "$page" = 2 ] && prev=apps || prev=apps-$((page - 1)); }
            [ "$page" -lt "$pages" ] && next=apps-$((page + 1))
            cat <<HTML
  <section class="screen apps-page" id="$id" aria-label="Apps, page $page of $pages">
    <div class="inner">
      <div class="page-head">
        <h2>Apps</h2>
        <span class="order">$count $noun, newest updates first</span>
HTML
            if [ "$pages" -gt 1 ]; then
                cat <<HTML
        <nav class="pager" aria-label="Pages">
          <button type="button" data-go="$prev" aria-label="Newer apps"$([ -z "$prev" ] && echo ' disabled')>&#8249;</button>
          <span>$page / $pages</span>
          <button type="button" data-go="$next" aria-label="Older apps"$([ -z "$next" ] && echo ' disabled')>&#8250;</button>
        </nav>
HTML
            fi
            printf '      </div>\n      <ul class="apps">\n'
        fi
        app "$pkg"
        i=$((i + 1))
    done
    printf '      </ul>\n    </div>\n  </section>\n'
}

pkgs=$(packages)
count=$(printf '%s\n' "$pkgs" | grep -c . || true)
[ "$count" = 1 ] && noun=app || noun=apps

mkdir -p public
cp site/*.png site/*.webp public/

{
    cat <<HTML
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<meta name="theme-color" content="#45193b" media="(prefers-color-scheme: dark)">
<meta name="theme-color" content="#fbf6f1" media="(prefers-color-scheme: light)">
<title>shellix-repo: more apps for Shellix</title>
<meta name="description" content="Extra apps for Shellix, the Linux command line for iPhone and iPad. Add the repository in one tap, then install apps with apk.">
<link rel="icon" href="favicon.png">
<link rel="apple-touch-icon" href="apple-touch-icon.png">
<style>
  :root {
    /* The Shellix brand colors: night plum, orchid, mist and gold (dark), cream, ink and orchid (light) */
    --ink: #45193b; --deep: #6a2a5d; --line: #6e3463; --line-soft: #57244d; --panel: rgba(45, 16, 39, .6);
    --text: #ffffff; --muted: #e8cfe0; --faint: #c9a6bf; --green: #ffc94a; --green-ink: #2d1027; --green-hover: #ffd77a;
    --display: -apple-system, "SF Pro Display", BlinkMacSystemFont, "Helvetica Neue", Helvetica, Arial, sans-serif;
    --mono: ui-monospace, "SF Mono", Menlo, Consolas, monospace;
    --bar: calc(84px + env(safe-area-inset-bottom));
    color-scheme: dark light;
  }
  @media (prefers-color-scheme: light) {
    :root { --ink: #fbf6f1; --deep: #f1dceb; --line: #e2cfda; --line-soft: #f1e6ec; --panel: rgba(255, 255, 255, .7);
            --text: #2d1027; --muted: #6e4a64; --faint: #85627a; --green: #96478a; --green-ink: #ffffff; --green-hover: #a3519a; }
  }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  html { background: var(--ink); color: var(--text); -webkit-text-size-adjust: 100%; }
  body { font: 17px/1.45 var(--display); min-height: 100svh; overflow: hidden; }
  ::selection { background: var(--green); color: var(--green-ink); }
  a { color: inherit; text-underline-offset: 3px; }
  :focus-visible { outline: 2px solid var(--green); outline-offset: 3px; border-radius: 6px; }

  /* Top: icon, name, and the two-screen switch */
  .top { position: fixed; inset: 0 0 auto; z-index: 3; display: flex; align-items: center; gap: 12px;
         padding: calc(14px + env(safe-area-inset-top)) 20px 12px; background: linear-gradient(var(--ink) 55%, transparent); }
  .brand { display: flex; align-items: center; gap: 10px; font-weight: 800; font-size: 17px; text-decoration: none; }
  .brand img { width: 34px; height: 34px; border-radius: 9px; }
  .tabs { margin-left: auto; display: flex; gap: 4px; position: relative; }
  .tabs a { padding: 6px 10px 10px; font-weight: 700; font-size: 15px; color: var(--faint); text-decoration: none; transition: color .3s; }
  .tabs a[aria-current="true"] { color: var(--text); }
  .cursor { position: absolute; bottom: 2px; left: 0; height: 4px; width: 20px; border-radius: 2px; background: var(--green);
            transition: transform .35s cubic-bezier(.16, 1, .3, 1), width .35s cubic-bezier(.16, 1, .3, 1); }

  /* The two screens, side by side, swiped */
  main { display: flex; height: 100svh; overflow-x: auto; overflow-y: hidden; scroll-snap-type: x mandatory;
         scrollbar-width: none; overscroll-behavior-x: contain; }
  main::-webkit-scrollbar { display: none; }
  .screen { flex: 0 0 100%; height: 100svh; overflow-y: auto; scroll-snap-align: start;
            padding: calc(88px + env(safe-area-inset-top)) 22px calc(var(--bar) + 28px); }
  .inner { max-width: 34rem; margin: 0 auto; }

  /* Screen one: add */
  #add { background: radial-gradient(120% 60% at 50% 0%, var(--deep), var(--ink) 70%); padding-top: 0; }
  #add .inner { display: flex; flex-direction: column; gap: 22px; }
  .art { display: block; width: calc(100% + 44px); margin: 0 -22px -34px; height: clamp(220px, 38svh, 380px); object-fit: cover;
         object-position: 46% 50%;
         -webkit-mask-image: radial-gradient(closest-side, #000 62%, transparent); mask-image: radial-gradient(closest-side, #000 62%, transparent); }
  h1 { font-size: clamp(46px, 13vw, 76px); line-height: .95; font-weight: 900; letter-spacing: -.035em; text-wrap: balance; }
  .blink { display: inline-block; width: .5em; height: .09em; margin-left: .06em; background: var(--green); border-radius: .045em;
           vertical-align: baseline; animation: blink 1.1s steps(1) infinite; }
  @keyframes blink { 50% { opacity: 0; } }
  .lead { color: var(--muted); font-size: 18px; max-width: 30ch; }
  .lead a { color: var(--text); }
  .label { font-size: 14px; font-weight: 600; color: var(--faint); margin-bottom: 8px; }
  .cmd { display: flex; align-items: flex-start; gap: 12px; border: 1px solid var(--line); border-radius: 14px;
         padding: 14px 14px 14px 16px; background: var(--panel); }
  .cmd code { flex: 1; font: 14px/1.55 var(--mono); color: var(--text); overflow-wrap: anywhere; }
  .copy { flex: none; font: 600 13px/1 var(--display); color: var(--green); background: none; border: 1px solid var(--line);
          border-radius: 8px; padding: 7px 10px; cursor: pointer; transition: background .2s, color .2s; }
  .copy:hover { background: var(--line-soft); }
  .copy.done { background: var(--green); color: var(--green-ink); border-color: var(--green); }
  .after { font-size: 15px; color: var(--muted); }
  .after code, .extra p code { font: 14px var(--mono); color: var(--text); }
  .extra { border-top: 1px solid var(--line); padding-top: 18px; }
  .extra h2 { font-size: 22px; letter-spacing: -.02em; }
  .extra p { margin-top: 4px; font-size: 15px; color: var(--muted); }
  .extra-actions { display: flex; flex-wrap: wrap; align-items: center; gap: 10px; margin-top: 12px; }
  .get { padding: 12px 18px; border: 1px solid var(--green); border-radius: 12px; color: var(--green); font-weight: 800; font-size: 16px;
         line-height: 1.2; text-decoration: none; transition: background .2s; }
  .get:hover { background: var(--line-soft); }
  .nowrap { white-space: nowrap; }
  .extra .extra-actions + p { margin-top: 12px; }
  .extra .copy { padding: 14px 12px; border-radius: 12px; }
  details { font-size: 15px; color: var(--muted); }
  summary { cursor: pointer; color: var(--faint); font-weight: 600; width: max-content; }
  details[open] summary { margin-bottom: 10px; }
  details p { margin-bottom: 10px; }
  details p.next { margin-top: 18px; }

  /* The app pages: 6 compact rows each */
  .apps-page { padding-top: calc(76px + env(safe-area-inset-top)); }
  .page-head { display: flex; flex-wrap: wrap; align-items: center; column-gap: 12px; }
  h2 { font-size: 34px; line-height: 1.1; font-weight: 900; letter-spacing: -.03em; }
  .order { order: 3; flex: 1 0 100%; font-size: 14px; color: var(--faint); }
  .pager { margin-left: auto; display: flex; align-items: center; gap: 6px; font: 13px var(--mono); color: var(--muted); font-variant-numeric: tabular-nums; }
  .pager button { width: 34px; height: 34px; border-radius: 10px; border: 1px solid var(--line); background: none; color: var(--text);
                  font-size: 20px; line-height: 1; cursor: pointer; transition: background .2s; }
  .pager button:hover:not(:disabled) { background: var(--line-soft); }
  .pager button:disabled { opacity: .3; cursor: default; }
  .apps { list-style: none; margin-top: 12px; border-top: 1px solid var(--line); }
  .app { padding: 12px 0 13px; border-bottom: 1px solid var(--line); }
  .app-head { display: flex; align-items: center; gap: 8px; }
  h3 { font-size: 19px; font-weight: 800; letter-spacing: -.01em; min-width: 0; overflow-wrap: anywhere; }
  h3 a { text-decoration: none; }
  h3 a:hover { text-decoration: underline; }
  .ver { font: 12px var(--mono); color: var(--faint); font-variant-numeric: tabular-nums; }
  .app-head .copy { margin-left: auto; text-decoration: none; }
  .app p { margin-top: 3px; font-size: 15px; line-height: 1.35; color: var(--muted); }
  .empty { margin-top: 26px; color: var(--muted); }
  .pages { display: contents; }

  /* Bottom: the one action, under the thumb */
  .bar { position: fixed; inset: auto 0 0; z-index: 3; padding: 14px 16px calc(14px + env(safe-area-inset-bottom));
         background: linear-gradient(transparent, var(--ink) 40%); }
  .add { display: block; max-width: 34rem; margin: 0 auto; padding: 19px; border-radius: 18px; text-align: center;
         background: var(--green); color: var(--green-ink); font-weight: 900; font-size: 20px; letter-spacing: -.01em; text-decoration: none;
         box-shadow: 0 10px 24px -6px rgba(0, 0, 0, .55); transition: transform .2s cubic-bezier(.16, 1, .3, 1), box-shadow .2s; }
  .add:hover { background: var(--green-hover); }
  .add:active { transform: scale(.98); }
  .add.add-inline { display: none; }
  .add small { display: block; margin-top: 3px; font-size: 13px; font-weight: 600; opacity: .7; }

  /* Wide screens: both side by side, nothing to swipe */
  @media (min-width: 880px) {
    body { overflow: auto; }
    .tabs { display: none; }
    main { height: auto; min-height: 100svh; overflow: visible; display: grid; grid-template-columns: 1.1fr 1fr; }
    .screen { height: auto; min-height: 100svh; overflow: visible; padding: 120px 56px 140px; }
    .pages { display: flex; overflow-x: auto; scroll-snap-type: x mandatory; scrollbar-width: none; border-left: 1px solid var(--line-soft); }
    .pages::-webkit-scrollbar { display: none; }
    .apps-page { padding-top: 120px; }
    #add { padding-top: 64px; }
    .art { height: 40svh; margin-bottom: -30px; }
    .bar { display: none; }
    .add.add-inline { display: block; margin: 4px 0 6px; }
  }
  @media (prefers-reduced-motion: reduce) {
    .blink { animation: none; }
    .cursor, .add { transition: none; }
    main { scroll-behavior: auto; }
  }
</style>
</head>
<body>
<header class="top">
  <a class="brand" href="https://github.com/jasjudge/shellix"><img src="favicon.png" alt="">shellix-repo</a>
  <nav class="tabs" aria-label="Screens">
    <a href="#add" aria-current="true">Add</a>
    <a href="#apps">Apps</a>
    <span class="cursor" aria-hidden="true"></span>
  </nav>
</header>

<main>
  <section class="screen" id="add">
    <div class="inner">
      <img class="art" src="pixel.webp" alt="" width="1600" height="900">
      <h1>More apps for Shellix<span class="blink" aria-hidden="true"></span></h1>
      <p class="lead">Extra apps for <a href="https://shellix.jasjudge.com">Shellix</a>, the Linux command line for iPhone and iPad. Add this repository once, then install apps with apk.</p>
      <a class="add add-inline" href="$ADD_LINK">Add to Shellix<small>Opens Shellix and types the command</small></a>
      <div>
        <p class="label">Or run this in Shellix</p>
        <div class="cmd"><code>$(show "$INSTALL")</code><button class="copy" type="button" data-copy="$INSTALL">Copy</button></div>
      </div>
      <p class="after">Then install an app with <code>apk add NAME</code>, and update them all with <code>apk upgrade</code>.</p>
      <section class="extra" aria-labelledby="claude">
        <h2 id="claude">Claude Code</h2>
        <p>Adds Anthropic's repository and installs Claude Code from it (about 340 MB). To update it later, run <code>apk update &amp;&amp; apk upgrade <span class="nowrap">claude-code</span></code>.</p>
        <div class="extra-actions">
          <a class="get" href="$CLAUDE_LINK">Install Claude</a>
          <button class="copy" type="button" data-copy="$CLAUDE">Copy command</button>
        </div>
        <p>Shellix opens and types the command. Press Return to run it.</p>
      </section>
      <details>
        <summary>Remove the repositories</summary>
        <p><b>Shellix repository.</b> Apps you already installed stay until you remove them with <code>apk del NAME</code>.</p>
        <div class="cmd"><code>$(show "$REMOVE")</code><button class="copy" type="button" data-copy="$REMOVE">Copy</button></div>
        <p class="next"><b>Anthropic's repository.</b> Claude Code stays until you remove it with <code>apk del <span class="nowrap">claude-code</span></code>.</p>
        <div class="cmd"><code>$(show "$CLAUDE_REMOVE")</code><button class="copy" type="button" data-copy="$CLAUDE_REMOVE">Copy</button></div>
      </details>
    </div>
  </section>

  <div class="pages">
HTML
    if [ "$count" -gt 0 ]; then
        app_pages
    else
        printf '  <section class="screen apps-page" id="apps">\n    <div class="inner">\n      <h2>Apps</h2>\n      <p class="empty">No apps yet. Check back soon.</p>\n    </div>\n  </section>\n'
    fi
    cat <<HTML
  </div>
</main>

<div class="bar">
  <a class="add" href="$ADD_LINK">Add to Shellix<small>Opens Shellix and types the command</small></a>
</div>

<script>
  // The green cursor under Add / Apps follows the swipe
  const main = document.querySelector("main"), tabs = [...document.querySelectorAll(".tabs a")],
        cursor = document.querySelector(".cursor");
  function place() {
    const i = Math.round(main.scrollLeft / main.clientWidth) ? 1 : 0, t = tabs[i];
    tabs.forEach((a, j) => a.setAttribute("aria-current", j === i));
    cursor.style.width = t.offsetWidth - 20 + "px";
    cursor.style.transform = "translateX(" + (t.offsetLeft + 10) + "px)";
  }
  const motion = () => matchMedia("(prefers-reduced-motion: reduce)").matches ? "auto" : "smooth";
  const go = id => document.getElementById(id).scrollIntoView({ behavior: motion(), block: "nearest", inline: "start" });
  tabs.forEach(a => a.addEventListener("click", e => { e.preventDefault(); go(a.hash.slice(1)); }));

  // The arrows between pages of apps
  document.querySelectorAll(".pager button").forEach(b => b.addEventListener("click", () => b.dataset.go && go(b.dataset.go)));
  main.addEventListener("scroll", place, { passive: true });
  addEventListener("resize", place);
  addEventListener("load", place);
  place();

  // Copy buttons
  document.querySelectorAll("button.copy").forEach(b => {
    const label = b.textContent;
    b.addEventListener("click", async () => {
      try { await navigator.clipboard.writeText(b.dataset.copy); b.textContent = "Copied"; b.classList.add("done"); }
      catch { b.textContent = "Select it"; }
      setTimeout(() => { b.textContent = label; b.classList.remove("done"); }, 1600);
    });
  });

  // Install buttons open Shellix, which types the command. If it doesn't open, the command is copied instead.
  // Only iPhones and iPads can have Shellix (an iPad says it's a Mac, but has a touch screen).
  const ios = /iPhone|iPad|iPod/.test(navigator.userAgent) || (/Macintosh/.test(navigator.userAgent) && navigator.maxTouchPoints > 1);
  document.querySelectorAll(".install").forEach(a => {
    const label = a.textContent;
    let busy = false;
    // Resolves to true when the page is left for another app, or false after 2 seconds
    const opened = () => new Promise(done => {
      const end = left => {
        clearTimeout(timer);
        document.removeEventListener("visibilitychange", hidden);
        removeEventListener("pagehide", gone);
        done(left);
      };
      const gone = () => end(true), hidden = () => document.hidden && end(true);
      const timer = setTimeout(() => end(document.hidden), 2000);
      document.addEventListener("visibilitychange", hidden);
      addEventListener("pagehide", gone);
    });
    a.addEventListener("click", async e => {
      if (!ios) e.preventDefault();
      if (busy) return;
      busy = true;
      const left = ios ? opened() : Promise.resolve(false);
      // Safari only allows copying that starts during the tap, so it starts now and gets its text later
      const text = left.then(l => { if (l) throw new Error("opened"); return new Blob([a.dataset.copy], { type: "text/plain" }); });
      text.catch(() => {});
      let copied = false;
      try { await navigator.clipboard.write([new ClipboardItem({ "text/plain": text })]); copied = true; } catch {}
      if (!await left) {
        a.textContent = copied ? "Copied" : a.dataset.copy;
        a.classList.toggle("done", copied);
        await new Promise(done => setTimeout(done, copied ? 1600 : 6000));
        a.textContent = label;
        a.classList.remove("done");
      }
      busy = false;
    });
  });
</script>
</body>
</html>
HTML
} > public/index.html

# The same apps as JSON, newest updates first, for the Apps page on shellix.jasjudge.com
json() { printf %s "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' | tr -d '\n\r\t'; }
{
    printf '{"repository":"%s","install":"%s","remove":"%s","add_link":"%s","apps":[' "$URL" "$(json "$INSTALL")" "$(json "$REMOVE")" "$ADD_LINK"
    first=1
    printf '%s\n' "$pkgs" | while read -r pkg; do
        [ -n "$pkg" ] || continue
        (
            set +eu
            pkgdesc= pkgver= pkgrel= url= srcdir= pkgdir=
            . "packages/$pkg/APKBUILD" >/dev/null 2>&1
            [ "$first" = 1 ] || printf ,
            printf '{"name":"%s","version":"%s","description":"%s","url":"%s"}' \
                "$(json "$pkg")" "$(json "$pkgver-r$pkgrel")" "$(json "$pkgdesc")" "$(json "$url")"
        )
        first=0
    done
    printf ']}\n'
} > public/apps.json
