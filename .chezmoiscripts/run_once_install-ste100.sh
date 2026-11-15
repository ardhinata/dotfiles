#!/usr/bin/env bash
# Install the optional ASD-STE100 second-pass checker on a new host.
#
# The ste100 CLI adds the dictionary and the part-of-speech checks that the
# local script in dot_agents/skills/asd-ste100/scripts/ste_check.py cannot do.
# The package is not on PyPI, so it installs from a pinned git commit, and the
# spaCy model comes from a GitHub release. Both steps need the network.
#
# The script is idempotent. It does nothing when the checker already works,
# and it never fails the apply.
set -uo pipefail

PIN="e193ecdd66b09ce81b7c611f1c841efd8ba84cc7"
TOOL_DIR="${HOME}/.local/share/uv/tools/asd-ste100-checker"
STE100="${HOME}/.local/bin/ste100"
MODEL_URL="https://github.com/explosion/spacy-models/releases/download/en_core_web_sm-3.8.0/en_core_web_sm-3.8.0-py3-none-any.whl"

log() { printf '[ste100] %s\n' "$*" >&2; }

if ! command -v uv >/dev/null 2>&1; then
	log "uv is missing, so the checker stays uninstalled."
	log "Install uv, then run the two commands in dot_agents/skills/asd-ste100/SKILL.md."
	exit 0
fi

if [ -x "${STE100}" ] && "${STE100}" doctor 2>/dev/null | grep -q 'spacy_model_load: ok'; then
	exit 0
fi

log "installing the checker"
uv tool install "asd-ste100-checker @ git+https://github.com/sourdough-bread/asd-ste100-checker@${PIN}" >&2 \
	|| { log "uv tool install failed. Run the commands in dot_agents/skills/asd-ste100/SKILL.md."; exit 0; }

uv pip install --python "${TOOL_DIR}/bin/python" "${MODEL_URL}" >&2 \
	|| { log "the spaCy model install failed. Run: uv pip install --python ${TOOL_DIR}/bin/python ${MODEL_URL}"; exit 0; }

if "${STE100}" doctor 2>&1 | grep -q 'spacy_model_load: ok'; then
	log "the checker is ready"
else
	log "the checker installed, but ste100 doctor does not report a loaded model."
fi

exit 0
