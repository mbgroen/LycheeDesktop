# Prints where goose is, for the tests: the installed package, or else fetched once into
# ~/.cache/lychee-test.   goose.sh <packaging/goose.json>
goose=/usr/lib/lychee-goose/goose
if [ ! -x $goose ]; then
    value() { python3 -c "import json,sys; print(json.load(open(sys.argv[1]))[sys.argv[2]])" "$json" "$1"; }
    json=$1; cache=~/.cache/lychee-test/goose-$(value version); goose=$cache/goose
    if [ ! -x $goose ]; then
        mkdir -p $cache
        curl -fsSL -o $cache/goose.tar.bz2 "$(value url)" && echo "$(value sha256)  $cache/goose.tar.bz2" | sha256sum -c --quiet >&2 \
            && tar xjf $cache/goose.tar.bz2 -C $cache ./goose && rm $cache/goose.tar.bz2 || { echo "goose could not be fetched" >&2; exit 1; }
    fi
fi
echo $goose
