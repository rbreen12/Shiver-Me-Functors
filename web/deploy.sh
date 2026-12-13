#!/bin/sh
# Builds the browser version and publishes it to the gh-pages branch of the
# remote given as the first argument (origin by default).
set -e
cd "$(dirname "$0")/.."
remote=${1:-origin}
dune build --profile release ./web/smf_web.bc.js
site=$(mktemp -d)
trap 'rm -rf "$site"' EXIT
cp -r web/index.html sounds "$site"
cp _build/default/web/smf_web.bc.js "$site/smf_web.js"
touch "$site/.nojekyll"
version=$(git rev-parse --short HEAD)
name=$(git config user.name)
email=$(git config user.email)
url=$(git remote get-url "$remote")
cd "$site"
git init -q -b gh-pages
git add .
git -c user.name="$name" -c user.email="$email" commit -q -m "deploy $version"
git push --force "$url" gh-pages
