# gancio-pkgs

Pacchetti per **gancio**, il Linux scritto da noi per il tablet Lenovo TB-X306X (aarch64).

Ogni pacchetto e' compilato dai sorgenti ufficiali (sha256 verificato), statico (musl),
per `aarch64`. Sul tablet si installa con `pkg install NOME`.

- `pkgs/NOME/recipe`: versione, sorgente, sha256 e comandi di compilazione
- Releases: i pacchetti compilati (`NOME-VERSIONE.tar.gz`), l'indice `index.txt` firmato
  e le sorgenti originali (per le licenze GPL)

Le licenze di ogni programma sono quelle dei progetti originali (file `LICENSE*`
dentro ogni pacchetto).
