# main app
run *args:
	odin run src/ -debug -vet -- {{args}}

run-asan *args:
	odin run src/ -debug -vet -sanitize:address -- {{args}}

build:
	odin build src/ -debug -vet -sanitize:address

run-release *args:
	odin run src/ -- {{args}}

build-release:
	odin build src/

# bundler
run-bundle *args:
	cd build_bundles && odin run . -debug -vet -- {{args}} && cd ..

run-bundle-asan *args:
	cd build_bundles && odin run build_bundles/ -debug -vet -sanitize:address -- {{args}} && cd ..

build-bundle:
	cd build_bundles &&  odin build build_bundles/ -debug -vet -sanitize:address && cd ..

run-bundle-release *args:
	cd build_bundles && odin run build_bundles/ -- {{args}} && cd ..

build-bundle-release:
	cd build_bundles && odin build build_bundles/ && cd ..
