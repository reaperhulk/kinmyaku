#!/bin/sh
# Runs every check that GitHub runs, in the same way: GitHub calls this file too.
# Run it and see it pass before each push. Name packages to run only those: ./test.sh Story
cd "$(dirname "$0")" || exit 1
export SEEDS="${SEEDS:-1000}"

if ! command -v swift >/dev/null; then
    docker=docker
    docker info >/dev/null 2>&1 || docker="sudo docker"
    exec $docker run --rm -e SEEDS="$SEEDS" ${REPORT:+-e REPORT=1} -v "$PWD:/kinmyaku" -w /kinmyaku swift:6.1-noble ./test.sh "$@"
fi

[ $# -gt 0 ] || set -- GameCore Puppets Story
echo "Testing $* on $SEEDS mountains"
for package in "$@"; do
    mkdir -p "$package/.build"
    # Optimized, because the mountains take many times as long without it, and in a build folder of its own.
    (cd "$package" && swift test -c release -Xswiftc -enable-testing --scratch-path .build/checks >.build/checks.log 2>&1; echo $? >.build/checks.status) &
done
wait

failed=0
for package in "$@"; do
    if [ "$(cat "$package/.build/checks.status")" = 0 ]; then
        echo "$package passed: $(grep 'Test run with' "$package/.build/checks.log")"
    else
        failed=1
        echo "$package FAILED:"
        grep -E 'error:|recorded an issue|failed after' "$package/.build/checks.log" || tail -40 "$package/.build/checks.log"
    fi
done
exit $failed
