# Makefile do ARA 388 — Complexidade computacional em Chapel.

.PHONY: build test demo grafico serve clean

build:
	./bin/ara388 --version

test:
	sh tests/testes.sh

demo:
	./bin/ara388 demo

grafico:
	./bin/ara388 grafico > assets/grafico.svg

serve:
	python3 src/web.py 3880

clean:
	rm -rf build
