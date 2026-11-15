#!/usr/bin/env bash
# Regenerate a clean PDF and a latexdiff track-changes PDF for the manuscript.
#
#   bash make_trackchanges.sh                      # v20 -> v21 (default)
#   bash make_trackchanges.sh A.tex B.tex tag      # explicit baseline / new / output tag
#
# latexdiff needs perl + Algorithm::Diff. On this machine:
#   PERL = C:/Program Files/Git/usr/bin/perl.exe (msys build)
#   Algorithm::Diff lives in C:/Users/Administrator/AppData/Local/Temp/perllib
#   if it is missing:
#     curl -sL "$(curl -s https://fastapi.metacpan.org/v1/download_url/Algorithm::Diff \
#       | grep -o '"download_url" : "[^"]*"' | sed 's/.*: "//;s/"$//')" | tar xz -C /tmp/perllib
#     cp /tmp/perllib/*/lib/Algorithm/Diff.pm /tmp/perllib/Algorithm/Diff.pm
#
# NOTE: PERL5LIB entries must use /c/... msys paths and ":" separators; "C:/..." is
# split by perl at the drive colon (yielding "C /Program Files/...").
set -e
cd "$(dirname "$0")"

BASE="${1:-solderbench_softwarex_draft.tex}"
NEW="${2:-solderbench_softwarex_draft_v21.tex}"
TAG="${3:-v21}"

PERL="/c/Program Files/Git/usr/bin/perl.exe"
LDIFF="/c/Users/Administrator/AppData/Local/Programs/MiKTeX/scripts/latexdiff/latexdiff"
export PERL5LIB="/c/Users/Administrator/AppData/Local/Temp/perllib:/c/Program Files/Git/usr/share/perl5/core_perl:/c/Program Files/Git/usr/lib/perl5/core_perl"

echo "[1/4] latexdiff ${BASE} -> ${NEW}"
"$PERL" "$LDIFF" --encoding=utf8 --allow-spaces "$BASE" "$NEW" > "solderbench_${TAG}_diff.tex"

echo "[2/4] post-process (booktabs \\noalign fix + emergencystretch)"
python - "$TAG" <<'PY'
import re, sys
tag = sys.argv[1]
p = "solderbench_%s_diff.tex" % tag
s = open(p, encoding="utf-8").read()
# latexdiff emits \DIFaddendFL (which performs a \let) immediately before
# \toprule/\midrule; that breaks booktabs' \noalign scan. Those markers are
# semantically no-ops, so drop them.
rules = r"\\toprule|\\midrule|\\bottomrule|\\addlinespace|\\cmidrule"
s = re.sub(r"(?:\\DIF(?:addbegin|addend|delbegin|delend)FL\s*)+(?=(?:" + rules + r"))", "", s)
if "emergencystretch" not in s:
    s = s.replace("\\begin{document}", "\\begin{document}\n\\setlength{\\emergencystretch}{4em}", 1)
open(p, "w", encoding="utf-8").write(s)
PY

echo "[3/4] clean PDF"
pdflatex -interaction=nonstopmode -halt-on-error -jobname="solderbench_${TAG}" "$NEW" > /dev/null
pdflatex -interaction=nonstopmode -halt-on-error -jobname="solderbench_${TAG}" "$NEW" > /dev/null
cp "solderbench_${TAG}.pdf" "solderbench_softwarex_draft_${TAG}.pdf"

echo "[4/4] track-changes PDF"
pdflatex -interaction=nonstopmode -halt-on-error -jobname="solderbench_${TAG}_tc" "solderbench_${TAG}_diff.tex" > /dev/null
pdflatex -interaction=nonstopmode -halt-on-error -jobname="solderbench_${TAG}_tc" "solderbench_${TAG}_diff.tex" > /dev/null
cp "solderbench_${TAG}_tc.pdf" "solderbench_softwarex_draft_${TAG}_trackchanges.pdf"

echo "done: solderbench_softwarex_draft_${TAG}.pdf / solderbench_softwarex_draft_${TAG}_trackchanges.pdf"
