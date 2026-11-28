#!/bin/sh
# Example inputs are made up for illustration.
set -e
cd "$(dirname "$0")/.."
LUA=${LUA:-lua}
$LUA bin/lusha-uplead-credit-quote --contacts 3000 --phones 400 --found 0.85
$LUA bin/lusha-uplead-credit-quote --contacts 900 --billing monthly --months 3 --api
$LUA bin/lusha-uplead-credit-quote --contacts 1200 --searched 600
