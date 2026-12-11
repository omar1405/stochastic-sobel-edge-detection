#!/usr/bin/env bash
# Build paper.pdf with pdflatex + bibtex (same as `latexmk -pdf paper.tex`).
set -e
cd "$(dirname "$0")"
pdflatex -interaction=nonstopmode -halt-on-error paper.tex > /dev/null
bibtex paper > /dev/null
pdflatex -interaction=nonstopmode -halt-on-error paper.tex > /dev/null
pdflatex -interaction=nonstopmode -halt-on-error paper.tex
