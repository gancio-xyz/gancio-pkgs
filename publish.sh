#!/bin/sh
# publish.sh: indice firmato + caricamento sulla release "packages" di GitHub.
# Firma con la chiave privata in ~/.config/gancio/pkg-sign.pem (mai nel repo).
set -eu
cd "$(dirname "$0")"
KEY=$HOME/.config/gancio/pkg-sign.pem
[ -f "$KEY" ] || { echo "manca $KEY"; exit 1; }
: > out/index.txt
for m in out/*.meta; do
	IFS="$(printf '\t')" read -r name ver file desc srcs < "$m"
	sum=$(shasum -a 256 "out/$file" | cut -d' ' -f1); size=$(stat -f %z "out/$file")
	printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$ver" "$file" "$sum" "$size" "$desc" >> out/index.txt
done
sort -o out/index.txt out/index.txt
docker run --rm -v "$PWD/out":/o -v "$KEY":/k.pem:ro alpine:3.21 sh -c \
	'apk add -q openssl >/dev/null; openssl pkeyutl -sign -rawin -inkey /k.pem -in /o/index.txt | base64 -w0 > /o/index.txt.sig'
gh release view packages >/dev/null 2>&1 || gh release create packages --title "packages" \
	--notes "Pacchetti per gancio (aarch64, statici). Indice: index.txt (firmato: index.txt.sig). Sorgenti originali allegate."
files="out/index.txt out/index.txt.sig"
for m in out/*.meta; do files="$files out/$(cut -f3 "$m")"; done
files="$files $(ls dl/*)"	# sorgenti originali di tutto (programmi e librerie)
gh release upload packages $files --clobber
cat out/index.txt | cut -f1,2,6
