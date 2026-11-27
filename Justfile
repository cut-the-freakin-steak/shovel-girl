# main app
run *args:
    odin run src/ -debug -vet -- {{ args }}

run-asan *args:
    odin run src/ -debug -vet -sanitize:address -- {{ args }}

build:
    odin build src/ -debug -vet

# bundler (release builds)
bundle *args:
    cd build_bundles && odin run build_bundles/ -- {{ args }} && cd ..

bundle-debug *args:
    cd build_bundles && odin run . -debug -vet -- {{ args }} && cd ..

bundle-asan-debug *args:
    cd build_bundles && odin run build_bundles/ -debug -vet -sanitize:address -- {{ args }} && cd ..
