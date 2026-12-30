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
# prima riga: quando e' stato fatto. "pkg" rifiuta un elenco piu' vecchio di quello che ha gia', cosi'
# nessuno puo' riproporre un elenco vecchio (firmato bene) con programmi che hanno falle note
{ printf '#serial\t%s\n' "$(date +%s)"; cat out/index.txt; } > out/index.new && mv out/index.new out/index.txt
# la chiave privata entra nel container: niente rete, cosi' non puo' uscirne
docker run --rm --network none --entrypoint /bin/sh -v "$PWD/out":/o -v "$KEY":/k.pem:ro ${SIGN_IMAGE:-$(docker image inspect gancio-pbuild >/dev/null 2>&1 && echo gancio-pbuild || echo alpine:3.21)} -c \
	'command -v openssl >/dev/null || { echo "serve un immagine con openssl (gancio-pbuild): qui dentro la rete e spenta"; exit 1; }
	openssl pkeyutl -sign -rawin -inkey /k.pem -in /o/index.txt -out /tmp/sig && base64 -w0 /tmp/sig > /o/index.txt.sig'
[ "${1:-}" != index ] || exit 0	# solo indice e firma, per provarlo da un server locale
gh release view packages >/dev/null 2>&1 || gh release create packages --title "packages" \
	--notes "Pacchetti per gancio (aarch64, statici). Indice: index.txt (firmato: index.txt.sig). Sorgenti originali allegate."
files="out/index.txt out/index.txt.sig"
for m in out/*.meta; do files="$files out/$(cut -f3 "$m")"; done
# sorgenti originali dei programmi pubblicati e delle loro librerie (quelle in lib/common.sh)
for f in $(sed -n 's/^[[:space:]]*src \([a-z][^ ]*\) .*/\1/p' lib/common.sh pkgs/*/recipe | sort -u); do files="$files dl/$f"; done
gh release upload packages $files --clobber
cat out/index.txt | cut -f1,2,6
