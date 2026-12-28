# Funzioni comuni per build.sh (dentro il container).
J=$(nproc)
P=$ROOT/out/prefix		# librerie statiche comuni
B=/tmp/b
mkdir -p $P $B $ROOT/out $ROOT/dl
export PKG_CONFIG_PATH=$P/lib/pkgconfig:$P/lib64/pkgconfig

# src FILE URL SHA256: scarica in dl/ (se manca) e verifica
src() {
	[ -f "$ROOT/dl/$1" ] || curl -fsSL -o "$ROOT/dl/$1" "$2"
	echo "$3  $ROOT/dl/$1" | sha256sum -c -s || { echo "sha256 errato: $1"; exit 1; }
	SOURCES="${SOURCES:-} $1"
}
# unpack FILE: estrae in $B e ci entra
unpack() {
	rm -rf $B/x; mkdir -p $B/x; tar -xf "$ROOT/dl/$1" -C $B/x; cd $B/x/*
}
# lic FILE...: licenze del programma nel pacchetto
lic() { mkdir -p $D$PREFIX/share/licenses/$NAME; cp "$@" $D$PREFIX/share/licenses/$NAME/; }
quiet() { "$@" >/tmp/log 2>&1 || { tail -40 /tmp/log; exit 1; }; }

dep_zlib() {
	[ -f $P/.zlib ] && return
	src zlib-1.3.1.tar.gz https://github.com/madler/zlib/releases/download/v1.3.1/zlib-1.3.1.tar.gz \
		9a93b2b7dfdac77ceba5a558a580e74667dd6fede4585b91eefb60f03b72df23
	unpack zlib-1.3.1.tar.gz; CFLAGS=-Os quiet ./configure --prefix=$P --static
	quiet make -j$J install; touch $P/.zlib; cd $ROOT
}
dep_ncurses() {
	[ -f $P/.ncurses ] && return
	src ncurses-6.5.tar.gz https://ftp.gnu.org/gnu/ncurses/ncurses-6.5.tar.gz \
		136d91bc269a9a5785e5f9e980bc76ab57428f604ce3e5a5a90cebc767971cc6
	unpack ncurses-6.5.tar.gz
	CFLAGS=-Os quiet ./configure --prefix=$P --without-shared --without-debug --without-ada \
		--without-cxx-binding --without-manpages --without-progs --without-tests \
		--enable-widec --enable-pc-files --with-pkg-config-libdir=$P/lib/pkgconfig \
		--with-terminfo-dirs=/usr/share/terminfo --with-default-terminfo-dir=/usr/share/terminfo \
		--disable-db-install
	quiet make -j$J; quiet make install; touch $P/.ncurses; cd $ROOT
}
dep_openssl() {
	[ -f $P/.openssl ] && return
	src openssl-3.0.15.tar.gz https://github.com/openssl/openssl/releases/download/openssl-3.0.15/openssl-3.0.15.tar.gz \
		23c666d0edf20f14249b3d8f0368acaee9ab585b09e1de82107c66e1f3ec9533
	unpack openssl-3.0.15.tar.gz
	quiet ./Configure linux-aarch64 no-shared no-tests no-engine no-dso no-legacy \
		--prefix=$P --libdir=lib --openssldir=/etc/ssl -Os
	quiet make -j$J; quiet make install_sw; touch $P/.openssl; cd $ROOT
}
dep_curl() {	# libcurl (per git via https)
	[ -f $P/.curl ] && return
	dep_openssl; dep_zlib
	src curl-8.11.1.tar.xz https://curl.se/download/curl-8.11.1.tar.xz \
		c7ca7db48b0909743eaef34250da02c19bc61d4f1dcedd6603f109409536ab56
	unpack curl-8.11.1.tar.xz
	quiet ./configure --prefix=$P --disable-shared --enable-static --with-openssl=$P \
		--with-zlib=$P --without-libpsl --without-brotli --without-zstd --without-libidn2 \
		--without-nghttp2 --disable-ldap --disable-manual --disable-docs \
		--with-ca-bundle=/etc/ssl/certs/ca-certificates.crt CFLAGS=-Os
	quiet make -j$J; quiet make install; touch $P/.curl; cd $ROOT
}
dep_protobuf() {
	[ -f $P/.protobuf ] && return
	dep_zlib
	src protobuf-cpp-3.21.12.tar.gz https://github.com/protocolbuffers/protobuf/releases/download/v21.12/protobuf-cpp-3.21.12.tar.gz \
		4eab9b524aa5913c6fffb20b2a8abf5ef7f95a80bc0701f3a6dbb4c607f73460
	unpack protobuf-cpp-3.21.12.tar.gz
	CXXFLAGS=-Os CPPFLAGS=-I$P/include LDFLAGS=-L$P/lib quiet ./configure --prefix=$P --disable-shared --enable-static --with-zlib
	quiet make -j$J; quiet make install; touch $P/.protobuf; cd $ROOT
}

# build_pkg NAME: ricetta -> out/NAME-VERSION-aarch64.tar.gz + out/NAME.meta
build_pkg() {
	NAME=$1; SOURCES=; STATIC_CHECK=1
	unset -f build 2>/dev/null || true
	. "$ROOT/pkgs/$NAME/recipe"
	PREFIX=/data/pkg/$NAME		# percorso finale sul tablet
	D=/tmp/dest/$NAME; rm -rf $D; mkdir -p $D$PREFIX/bin
	echo "== $NAME $VERSION"
	build
	cd $ROOT
	if [ "$STATIC_CHECK" = 1 ]; then
		for f in $D$PREFIX/bin/* $D$PREFIX/libexec/*/* ; do
			[ -f "$f" ] && [ ! -L "$f" ] || continue
			file "$f" | grep -q ELF || continue
			file "$f" | grep -qE "statically linked|static-pie" || { echo "non statico: $f"; exit 1; }
			strip "$f" 2>/dev/null || true
		done
	fi
	[ -f "$ROOT/pkgs/$NAME/install" ] && cp "$ROOT/pkgs/$NAME/install" $D$PREFIX/.install
	T=$NAME-$VERSION-aarch64.tar.gz
	tar -czf $ROOT/out/$T -C $D$PREFIX .
	printf '%s\t%s\t%s\t%s\t%s\n' "$NAME" "$VERSION" "$T" "$DESC" "${SOURCES# }" > $ROOT/out/$NAME.meta
	ls -l $ROOT/out/$T
}
