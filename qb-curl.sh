#!/usr/bin/env bash

# Execute curl requests with cookies from qutebrowser.

set -euo pipefail

# get all cookies for a domain from the qutebrowser cookies cache db
get_cookies () {
  sqlite3 \
    -bail \
    -ifexists \
    -newline ";" \
    -readonly \
    -safe \
    -separator = \
    ~/.local/share/qutebrowser/webengine/Cookies "
    select name, value
    from cookies
    where host_key = '${1?url missing}';
  "
}

# extract the domain name from a string
extract_domain () {
  local domain=${1#http://}
  domain=${domain#https://}
  domain=${domain%%:*}
  domain=${domain%%/*}
  echo "$domain"
}

help () {
  echo "Usage: ${0##*/} -r url [curl options]"
  echo "       ${0##*/} -d url [curl options]"
  echo "       ${0##*/} -h"
}

if [[ $1 != -* ]]; then
  help >&2
  exit 2
fi

getopts dhr FLAG
shift
case $FLAG in
  d)
    # dump final curl command to stdout
    # this is useful to eliminate the overhead of sqlite3 when doing benchmarks
    domain=$(extract_domain "$1")
    cookies=$(get_cookies "$domain")
    printf 'curl -b %q' "$cookies"
    printf ' %q' "$@"
    printf '\n'
    ;;
  h) help;;
  r)
    domain=$(extract_domain "$1")
    cookies=$(get_cookies "$domain")
    curl -b "$cookies" "$@"
    ;;
  *) help; exit 2;;
esac
