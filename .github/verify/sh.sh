#!/bin/bash
# run README block: heading n [sed]
b=$(python3 $GITHUB_WORKSPACE/.github/verify/x.py $GITHUB_WORKSPACE/README.md "$1" $2); [ -n "$3" ] && b=$(sed "$3" <<<"$b")
echo "----- $1 [$2]"; echo "$b" | sed 's/^/| /'; echo "$b" > /tmp/b.sh
sg docker -c "bash -e /tmp/b.sh" 2>&1 | tail -30; exit ${PIPESTATUS[0]}
