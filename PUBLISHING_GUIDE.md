# Otto Analytics — How to Publish a New Report

This is the manual process for adding a finished report to the public website
(the `reports` repo, served via GitHub Pages). Publishing is **deliberate and
manual by design** — only reports you've decided are finished and cleared for
public view should ever land here. Your private `mission-control` repo and the
archiving pipeline already back up *every* report automatically; this is the
separate, curated, public shelf.

---

## The mental model

- **Two separate repos.** `mission-control` = private (code, memos, data — never public).
  `reports` = public (only finished PDFs + the site files). They never mix.
- **The site has three moving parts:**
  1. `reports/<slug>.pdf` — the actual report PDF (e.g. `reports/nvda.pdf`)
  2. A few lines in `viewer.html` registering the slug → PDF path
  3. A card block in `index.html` so the report shows on the landing page
- A "slug" is just a short lowercase id for the report, usually the ticker
  (e.g. `nvda`, `mrcy`, `bzai`).

---

## One-time setup (already done, for reference)

The public repo lives locally at `~/Downloads/reports` (or wherever you cloned it).
If it's not on your machine, re-clone it:

```
cd ~/Downloads && git clone https://github.com/Otto-Analytics/reports.git
```

---

## Publishing a new report — step by step

Say you've just finished a report on NVIDIA ($NVDA). Slug = `nvda`.

### Step 1 — Generate the PDF
Open the styled report in Mission Control
(`localhost:3737/api/research/report?id=<run path>`), then Cmd+P → Save as PDF.
Save it somewhere you can find it (e.g. Downloads).

### Step 2 — Copy the PDF into the repo, renamed to the slug
```
cp ~/Downloads/Otto_Analytics___NVDA_Research_Note.pdf ~/Downloads/reports/reports/nvda.pdf
```
(Note the double `reports/reports/` — the repo is named `reports` and the PDFs
live in a `reports/` subfolder inside it. That's correct.)

### Step 3 — Register the slug in viewer.html
Open `~/Downloads/reports/viewer.html` in any text editor. Find the `REPORTS`
block near the bottom:

```
var REPORTS = {
  bzai: 'reports/bzai.pdf',
  mrcy: 'reports/mrcy.pdf'
};
```

Add a line for the new report:

```
var REPORTS = {
  bzai: 'reports/bzai.pdf',
  mrcy: 'reports/mrcy.pdf',
  nvda: 'reports/nvda.pdf'
};
```

(Mind the comma at the end of the previous line.)

### Step 4 — Add a card to index.html
Open `~/Downloads/reports/index.html`. Find the `<main class="reports">` section
with the existing cards. Copy one card block and paste it at the **top** of the
list (newest first), then edit the three things: the `href` slug, the ticker, and
the company name. A card looks like this:

```
    <a class="card" href="viewer.html?r=nvda">
      <div class="card-top">
        <span class="ticker">NVDA</span>
        <span class="company">NVIDIA Corporation</span>
      </div>
      <div class="meta">Investment Memorandum · [DATE] &nbsp;·&nbsp; <span class="arrow">Read note →</span></div>
    </a>
```

Update `href="viewer.html?r=nvda"`, the ticker, the company, and the date.
(There's a comment in the file showing exactly this.)

### Step 5 — Commit and push (publishes it live)
```
cd ~/Downloads/reports && git add -A && git commit -m "Publish NVDA research note" && git push
```

Within a minute or two, the report is live on the public site. Done.

---

## A few important notes

- **Publishing is public and hard to undo.** Once pushed, anyone can see it and
  Google may index it. Only push reports you've decided are final. There is no
  "draft" state here — if it's in this repo, it's public.

- **Never put anything but finished PDFs and site files in this repo.** No memos,
  no `server.js`, no portfolio data, no notes. The repo is public; treat
  everything in it as visible to the world.

- **To remove a report from the site:** delete its PDF, remove its line from
  `viewer.html`'s REPORTS map, delete its card from `index.html`, then commit and
  push. (Note: it stays in git *history* even after removal — see the caution
  about un-publishing.)

- **If `git push` ever asks for a password:** username is `Otto-Analytics`,
  password is your GitHub Personal Access Token (the classic one, in your password
  manager — not your account password).

---

## The faster way (once the publish.sh script is set up)

A helper script can collapse Steps 2–5 into one command. After generating and
saving the PDF, you'd run something like:

```
./publish.sh nvda "NVDA" "NVIDIA Corporation"
```

…and it copies the PDF, updates both files, commits, and pushes. The manual steps
above are the fallback if the script ever breaks, and they're what the script
automates under the hood — so it's worth understanding them.
