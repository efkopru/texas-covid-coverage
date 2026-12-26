# Copyright (c) 2026 Esad Kopru. Apache License 2.0 (LICENSE-CODE): copies must keep this notice and the NOTICE file,
# which says how to cite this work. https://github.com/efkopru/texas-covid-coverage
# SPDX-License-Identifier: Apache-2.0

# _credit.R -- who made this work, how to cite it, and under what terms it may be reused.
#
# The one place these are written down. The documents, the site, the figures and the PDF take them from here;
# README.md, DETAILS.md, docs/01_source_inventory.md, CITATION.cff and NOTICE are typed by hand, and
# R/11_render_report.R stops if one of them no longer carries the same reference.

CREDIT <- list(
  author = "Esad Kopru", cite_name = "Kopru, E.", index_name = "Kopru, Esad", year = "2026",
  title = "Texas COVID-19 vaccination coverage: Bayesian spatiotemporal small-area analysis",
  url = "https://github.com/efkopru/texas-covid-coverage", site = "https://efkopru.github.io/texas-covid-coverage/",
  licence = "CC BY 4.0", licence_url = "https://creativecommons.org/licenses/by/4.0/")
CREDIT <- within(CREDIT, {
  copyright <- paste("\u00a9", year, author)
  # the line under every figure and chart, and at the foot of every printed page
  short <- paste(copyright, licence, sub("^https://", "", url), sep = " \u00b7 ")
  cite <- sprintf("%s (%s). %s. %s", cite_name, year, title, url)
  cite_md <- sprintf("%s (%s). *%s*. <%s>", cite_name, year, title, url)
  # the braces keep the capitals of names; no two in a row, which would look like a template marker
  bibtex <- sprintf('@misc{kopru%s_texas_vaccination,\n  author = {%s},\n  title  = "%s",\n  year   = {%s},\n  url    = {%s}\n}',
                    year, index_name, gsub("(Texas|COVID-19|Bayesian)", "{\\1}", title), year, url)
})

# The section "How to cite and reuse" of every document. `root` is the way from the document to the project folder.
credit_section <- function(root = "../") c(
  "## How to cite and reuse", "",
  paste0("Copyright ", CREDIT$copyright, ". Please cite this work as:"), "",
  paste(">", CREDIT$cite_md), "",
  sprintf("- **Text, figures, result tables and the website** are under the [Creative Commons Attribution 4.0 licence](%s)", CREDIT$licence_url),
  sprintf("  (%s). Anyone who shares or adapts any part must credit %s, link to the source and to the licence, and say", CREDIT$licence, CREDIT$author),
  "  what was changed.",
  sprintf("- **The code** is under the [Apache License 2.0](%sLICENSE-CODE). Copies must keep the copyright notice and the", root),
  sprintf("  [NOTICE](%sNOTICE) file, which holds this reference.", root),
  "- **The source records** in `data/raw/` belong to the agencies and publishers they came from. These licences do not",
  "  cover them.")

# {{v:credit_...}} values for the templates
credit_values <- function() setNames(CREDIT, paste0("credit_", names(CREDIT)))

# Tags for the head of a web page: search engines, reference managers and browsers read the author and the terms from them
credit_head <- function(title) paste0(
  sprintf('<meta name="author" content="%s">', CREDIT$author),
  sprintf('<meta name="copyright" content="%s. %s">', CREDIT$copyright, CREDIT$licence),
  sprintf('<link rel="license" href="%s">', CREDIT$licence_url),
  sprintf('<meta name="citation_title" content="%s">', title),
  sprintf('<meta name="citation_author" content="%s">', CREDIT$index_name),
  sprintf('<meta name="citation_publication_date" content="%s">', CREDIT$year),
  sprintf("\n<!-- Copyright %s. Text, figures and tables: %s. Code: Apache License 2.0.\n     Cite as: %s -->\n", CREDIT$copyright, CREDIT$licence, CREDIT$cite))
