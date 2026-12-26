# Copyright (c) 2026 Esad Kopru. Apache License 2.0 (LICENSE-CODE): copies must keep this notice and the NOTICE file,
# which says how to cite this work. https://github.com/efkopru/texas-covid-coverage
# SPDX-License-Identifier: Apache-2.0

# 11_render_report.R -- turn the Markdown documents into self-contained HTML.
#
#   Rscript --vanilla R/11_render_report.R
#
# docs/00_summary.md          -> docs/00_summary.html         (figures embedded)
#                             -> docs/00_summary.pdf          (printed from the HTML copy by Edge or Chrome,
#                                                              if one of them is installed; see the end)
# docs/01_source_inventory.md -> docs/01_source_inventory.html
# docs/02_report.md           -> docs/02_report.html          (figures embedded)
# docs/03_early_rollout.md    -> docs/03_early_rollout.html   (figures embedded)
# The Markdown files stay the source of truth; the HTML is only for reading. For that it gets a contents list, a
# bar with links to the interactive map and the other documents, and links on "section 4.5" and the like.

source("R/_common.R")
stopifnot(requireNamespace("commonmark", quietly = TRUE), requireNamespace("base64enc", quietly = TRUE))

css <- "
:root { --surface:#fcfcfb; --ink:#0b0b0b; --ink2:#52514e; --muted:#898781; --rule:#e1e0d9; --accent:#1c5cab; --wash:#f3f2ee; }
@media (prefers-color-scheme: dark) { :root { --surface:#1a1a19; --ink:#f0efec; --ink2:#c3c2b7; --muted:#898781; --rule:#383835; --accent:#86b6ef; --wash:#232321; } }
* { box-sizing: border-box; }
body { margin:0; background:var(--surface); color:var(--ink); font:16px/1.6 system-ui,-apple-system,'Segoe UI',sans-serif; overflow-wrap: break-word; }
main { max-width: 60rem; margin: 0 auto; padding: 2.5rem 1.25rem 5rem; }
h1 { font-size: 1.9rem; line-height: 1.2; margin: 0 0 1rem; }
h2 { font-size: 1.35rem; margin: 2.6rem 0 0.6rem; padding-top: 1.2rem; border-top: 1px solid var(--rule); }
h3 { font-size: 1.08rem; margin: 1.8rem 0 0.4rem; }
p, li { max-width: 46rem; }
a { color: var(--accent); }
code { font: 0.86em ui-monospace, Consolas, monospace; background: var(--wash); padding: 0.08em 0.3em; border-radius: 3px; overflow-wrap: anywhere; }
pre { background: var(--wash); padding: 0.9rem 1rem; border-radius: 6px; overflow-x: auto; }
pre code { background: none; padding: 0; }
img { max-width: 100%; height: auto; display: block; margin: 1.2rem 0 0.3rem; border: 1px solid var(--rule); border-radius: 6px; background:#fcfcfb; }
.tablewrap { overflow-x: auto; margin: 1rem 0 1.4rem; }
table { border-collapse: collapse; font-size: 0.88rem; font-variant-numeric: tabular-nums; min-width: 60%; }
th, td { padding: 0.38rem 0.7rem; border-bottom: 1px solid var(--rule); text-align: left; vertical-align: top; }
th { color: var(--ink2); font-weight: 600; border-bottom: 2px solid var(--rule); }
td[align=right], th[align=right] { text-align: right; }
.interval { white-space: nowrap; }
table:has(th:nth-child(10)) { font-size: 0.8rem; }          /* ten columns or more: tighter, so that the text has room */
table:has(th:nth-child(10)) :is(th, td) { padding: 0.36rem 0.4rem; }
thead:not(:has(th:not(:empty))) { display: none; }   /* a header row with no text in it */
/* the bar on top; the contents list, which stands beside the text where there is room and above it where there is not */
.bar { position: sticky; top: 0; z-index: 2; background: var(--surface); border-bottom: 1px solid var(--rule); }
.bar nav { display: flex; gap: 1.15rem; max-width: 60rem; margin: 0 auto; padding: 0.55rem 1.25rem; font-size: 0.88rem; white-space: nowrap; overflow-x: auto; scrollbar-width: none; }
.bar a { color: var(--ink2); text-decoration: none; }
.bar a:hover { color: var(--ink); text-decoration: underline; }
.bar [aria-current] { font-weight: 600; }
h2, h3, .toc { scroll-margin-top: 3.2rem; }
.toc { margin: 1.6rem 0 0; padding: 0.8rem 1.1rem 0.9rem; background: var(--wash); border-radius: 6px; font-size: 0.9rem; line-height: 1.45; }
.toc p { margin: 0 0 0.35rem; font-weight: 600; }
.toc ul { list-style: none; margin: 0; padding: 0; }
.toc ul ul { padding-left: 0.9rem; }
.toc li { max-width: none; padding: 0.13rem 0; }
.toc a { color: var(--ink2); text-decoration: none; }
.toc a:hover { color: var(--accent); text-decoration: underline; }
@media (min-width: 44rem) and (max-width: 79.99rem) { .toc > ul { columns: 2; column-gap: 2rem; } .toc > ul > li { break-inside: avoid; } }
@media (min-width: 80rem) {
  main, .bar nav { margin-left: max(18.5rem, calc(50vw - 30rem)); }
  .bar .up { display: none; }
  .toc { position: fixed; top: 3.2rem; bottom: 0; left: calc(max(18.5rem, 50vw - 30rem) - 17.5rem); width: 16.5rem; margin: 0; padding: 1.1rem 0.6rem 1.5rem 0; background: none; overflow-y: auto; }
}
blockquote { margin: 1rem 0; padding: 0.2rem 1rem; border-left: 3px solid var(--rule); color: var(--ink2); }
.credit { margin-top: 3rem; padding-top: 0.8rem; border-top: 1px solid var(--rule); color: var(--ink2); font-size: 0.85rem; }
/* on paper: always the light colours, full-width text, and no figure or table row split across pages */
@page { size: Letter; margin: 19mm 19mm 20mm;
  @bottom-left { content: '{{credit}}'; font: 7.5pt system-ui,-apple-system,'Segoe UI',sans-serif; color: #6f6d67; }
  @bottom-right { content: counter(page) ' / ' counter(pages); font: 7.5pt system-ui,-apple-system,'Segoe UI',sans-serif; color: #6f6d67; } }
@media print {
  .bar, .toc, .credit { display: none; }   /* on paper the credit stands at the foot of every page */
  :root { --surface:#ffffff; --ink:#0b0b0b; --ink2:#3a3936; --muted:#6f6d67; --rule:#cfcdc4; --accent:#1c5cab; --wash:#f3f2ee; }
  body { font-size: 10.5pt; line-height: 1.45; }
  main { max-width: none; padding: 0; }
  h1 { font-size: 19pt; } h2 { font-size: 13.5pt; margin-top: 1.5rem; padding-top: 0.8rem; } h3 { font-size: 11.5pt; }
  h1, h2, h3 { break-after: avoid; }
  p, li { max-width: none; orphans: 3; widows: 3; }
  img { max-height: 133mm; width: auto; margin-left: auto; margin-right: auto; break-inside: avoid; }
  p:has(> img) { break-after: avoid; margin-bottom: 0; }
  .tablewrap { overflow: visible; break-inside: avoid; } table { width: 100%; font-size: 9pt; } tr { break-inside: avoid; }
  p:has(+ .tablewrap) { break-after: avoid; }
}
"
css <- sub("{{credit}}", CREDIT$short, css, fixed = TRUE)
credit_foot <- sprintf('<footer class="credit">%s. Text, figures and tables: <a href="%s" rel="license">%s</a>. <a href="#how-to-cite-and-reuse">How to cite and reuse</a></footer>',
                       CREDIT$copyright, CREDIT$licence_url, CREDIT$licence)

# The files typed by hand must carry the same reference as R/_credit.R
for (f in c("README.md", "DETAILS.md", "docs/01_source_inventory.md", "outputs/README.md", "data/README.md", "CITATION.cff", "NOTICE")) {
  t <- paste(readLines(f, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  need <- if (f == "CITATION.cff") c(CREDIT$title, CREDIT$url, "family-names: Kopru", "given-names: Esad") else if (f == "NOTICE") CREDIT$cite else CREDIT$cite_md
  if (!all(vapply(need, grepl, TRUE, x = t, fixed = TRUE))) stop(f, " does not carry the reference in R/_credit.R")
}

# The documents by the names the bar gives them. The map's address holds in the project folder and on the web copy.
DOCS <- c("00_summary.html" = "Summary", "01_source_inventory.html" = "Sources", "02_report.html" = "Full report",
          "03_early_rollout.html" = "Early rollout")
document_bar <- function(this) {
  link <- ifelse(names(DOCS) == this, sprintf('<span aria-current="page">%s</span>', DOCS), sprintf('<a href="%s">%s</a>', names(DOCS), DOCS))
  paste0('<header class="bar"><nav aria-label="Documents"><a class="up" href="#contents">Contents</a><a href="../site/index.html">Interactive map</a>',
         paste(link, collapse = ""), "</nav></header>\n")
}
# Gives every heading the anchor that GitHub gives it (so that a link to a section works in both places), turns mentions
# of a numbered section into links to it, and puts a contents list before the first section.
add_navigation <- function(body) {
  h <- gregexpr("<h[23]>.*?</h[23]>", body, perl = TRUE)
  heading <- regmatches(body, h)[[1]]
  level <- substr(heading, 3, 3); title <- gsub("</?h[23]>", "", heading)
  id <- gsub(" ", "-", gsub("[^a-z0-9 _-]", "", tolower(gsub("<[^>]+>|&[a-z]+;", "", title))))
  stopifnot(length(id) > 1, level[1] == "2", nzchar(id), !anyDuplicated(id))
  regmatches(body, h)[[1]] <- sprintf('<h%s id="%s">%s</h%s>', level, id, title, level)
  # Left alone: sections of another document ("section 7 of the main report", "its section 4") and numbers not found here
  target <- setNames(id, sub("^([0-9]+([.][0-9]+)?).*$", "\\1", title))
  m <- gregexpr("(?<!its\\s)\\b[Ss]ections?\\s[0-9]([.][0-9])?((, | and | to )[0-9]([.][0-9])?)*(?![0-9])(?!\\sof\\b)", body, perl = TRUE)
  regmatches(body, m)[[1]] <- vapply(regmatches(body, m)[[1]], function(s) {
    k <- gregexpr("[0-9]([.][0-9])?", s); n <- regmatches(s, k)[[1]]
    if (length(n) == 1) return(if (n %in% names(target)) sprintf('<a href="#%s">%s</a>', target[[n]], s) else s)
    regmatches(s, k)[[1]] <- vapply(n, function(x) if (x %in% names(target)) sprintf('<a href="#%s">%s</a>', target[[x]], x) else x, "")
    s
  }, "")
  item <- sprintf('<a href="#%s">%s</a>', id, title)
  part <- tapply(seq_along(id), cumsum(level == "2"), function(i)
    paste0("<li>", item[i[1]], if (length(i) > 1) paste0("<ul>", paste0("<li>", item[i[-1]], "</li>", collapse = ""), "</ul>"), "</li>"))
  contents <- paste0('<nav class="toc" id="contents" aria-label="Contents"><p>Contents</p><ul>', paste(part, collapse = ""), "</ul></nav>\n")
  sub("<h2 ", paste0(contents, "<h2 "), body, fixed = TRUE)
}

# title and description go into the head, where search engines and link previews look for them
render <- function(md_file, html_file, title, description) {
  txt <- paste(readLines(md_file, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  body <- add_navigation(commonmark::markdown_html(txt, extensions = c("table", "autolink", "strikethrough")))
  # embed local PNG figures
  m <- gregexpr('<img src="([^"]+[.]png)"', body)
  srcs <- unique(sub('<img src="', "", sub('"$', "", regmatches(body, m)[[1]])))
  for (s in srcs) {
    f <- normalizePath(file.path(dirname(md_file), s), mustWork = FALSE)
    if (file.exists(f)) body <- gsub(paste0('src="', s, '"'), paste0('src="', base64enc::dataURI(file = f, mime = "image/png"), '"'), body, fixed = TRUE)
  }
  # links between these documents point at their HTML versions (other
  # Markdown files, such as the README, have no HTML copy and keep their link)
  body <- gsub('href="(00_summary|01_source_inventory|02_report|03_early_rollout)[.]md(#[^"]*)?"', 'href="\\1.html\\2"', body)
  # in a table, a line may break between an estimate and its interval but not inside the interval
  body <- gsub("<td>(-?[0-9.,]+) ([(]-?[0-9.,]+ to -?[0-9.,]+[)])</td>", '<td>\\1 <span class="interval">\\2</span></td>', body)
  body <- gsub("<table>", '<div class="tablewrap"><table>', body, fixed = TRUE)
  body <- gsub("</table>", "</table></div>", body, fixed = TRUE)
  html <- paste0('<!doctype html>\n<html lang="en"><head><meta charset="utf-8">',
                 '<meta name="viewport" content="width=device-width, initial-scale=1">',
                 "<title>", title, "</title>", '<meta name="description" content="', description, '">', credit_head(title),
                 "<style>", css, "</style></head><body>\n", document_bar(basename(html_file)), "<main>\n", body, credit_foot, "\n</main></body></html>\n")
  con <- file(html_file, open = "wb"); writeLines(enc2utf8(html), con, useBytes = TRUE); close(con)
  msg("Wrote %s (%.1f MB)", html_file, file.size(html_file) / 1e6)
}
if (file.exists("docs/00_summary.md")) render("docs/00_summary.md", "docs/00_summary.html", "Texas vaccination study: summary report",
  paste("Summary of a Bayesian spatiotemporal analysis of first-dose COVID-19 vaccination coverage across Texas counties,",
        "December 2020 to May 2023: main findings, key numbers and limitations."))
render("docs/01_source_inventory.md", "docs/01_source_inventory.html", "Texas vaccination study: source inventory",
  paste("Every source of the Texas county vaccination study, what was verified in it, and why the age group, time",
        "intervals and study period differ from the proposal."))
if (file.exists("docs/02_report.md")) render("docs/02_report.md", "docs/02_report.html", "Texas vaccination study: report",
  paste("Full report of a Bayesian spatiotemporal analysis of COVID-19 vaccination coverage across Texas counties,",
        "May 2021 to May 2023: methods, results, model checks and limitations."))
if (file.exists("docs/03_early_rollout.md")) render("docs/03_early_rollout.md", "docs/03_early_rollout.html",
                                                    "Texas vaccination study: early rollout extension",
  paste("Extension of the Texas county vaccination study back to the first doses, December 2020 to May 2021, under an",
        "explicit assumption about recipients who had no county on record."))

# ---------------------------------------------------------------------------
# PDF copy of the summary, for readers who do not have this folder.
# A Chromium-based browser (Microsoft Edge or Google Chrome) prints the HTML
# copy; if none is installed the step is skipped with a message. Set the
# environment variable TXCOV_BROWSER to the browser's program file to choose one.
# Links are turned into plain text first: a PDF would store them as absolute
# paths on this computer, which mean nothing to another reader and name the
# user's own folders. Page headers and footers are off for the same reason.
# ---------------------------------------------------------------------------
find_browser <- function() {
  cand <- c(Sys.getenv("TXCOV_BROWSER"),
            file.path(Sys.getenv("ProgramFiles(x86)"), "Microsoft/Edge/Application/msedge.exe"),
            file.path(Sys.getenv("ProgramFiles"), "Microsoft/Edge/Application/msedge.exe"),
            file.path(Sys.getenv("ProgramFiles"), "Google/Chrome/Application/chrome.exe"),
            file.path(Sys.getenv("LOCALAPPDATA"), "Google/Chrome/Application/chrome.exe"),
            "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge",
            "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
            unname(Sys.which(c("microsoft-edge", "google-chrome", "chromium", "chromium-browser"))))
  cand <- cand[nzchar(cand) & file.exists(cand) & !dir.exists(cand)]
  if (length(cand)) cand[1] else NA_character_
}
html_to_pdf <- function(html_file, pdf_file) {
  exe <- find_browser()
  if (is.na(exe)) { msg("No Edge or Chrome found, so %s was not written", pdf_file); return(invisible(FALSE)) }
  html <- paste(readLines(html_file, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  html <- gsub("(?s)<header.*?</header>|<nav.*?</nav>", "", html, perl = TRUE)      # links are of no use on paper
  html <- gsub('<a [^>]*>(.*?)</a>', "\\1", html, perl = TRUE)
  stopifnot(!grepl("<a ", html, fixed = TRUE))
  work <- tempfile("txcov_pdf_"); dir.create(work)
  on.exit(unlink(work, recursive = TRUE), add = TRUE)
  src <- file.path(work, "summary.html")
  con <- file(src, open = "wb"); writeLines(enc2utf8(html), con, useBytes = TRUE); close(con)
  out <- file.path(normalizePath(dirname(pdf_file), winslash = "/"), basename(pdf_file))
  if (file.exists(out)) file.remove(out)
  url <- paste0("file:///", sub("^/", "", utils::URLencode(normalizePath(src, winslash = "/"))))
  args <- c("--headless=new", "--disable-gpu", "--no-first-run", "--no-default-browser-check", "--disable-background-networking",
            "--disable-component-update", "--disable-sync", "--no-pdf-header-footer", "--print-to-pdf-no-header",
            paste0("--user-data-dir=", shQuote(file.path(work, "profile"))), paste0("--print-to-pdf=", shQuote(out)), shQuote(url))
  system2(exe, args, stdout = FALSE, stderr = FALSE)
  ok <- file.exists(out) && file.size(out) > 20000
  if (ok) msg("Wrote %s (%.1f MB), printed by %s", pdf_file, file.size(out) / 1e6, basename(exe))
  else msg("The browser did not produce %s", pdf_file)
  invisible(ok)
}
if (file.exists("docs/00_summary.html")) html_to_pdf("docs/00_summary.html", "docs/00_summary.pdf")
