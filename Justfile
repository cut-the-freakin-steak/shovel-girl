# main app
run *args:
    odin run src/ -debug -- {{ args }}

run-asan *args:
    odin run src/ -debug -sanitize:address -- {{ args }}

build:
    odin build src/ -debug

check:
    odin check src/ -debug -vet

# bundler (release builds)
bundle *args:
    cd odin-bundler && odin run . -- {{ args }} && cd ..

bundle-debug *args:
    cd odin-bundler && odin run . -debug -- {{ args }} && cd ..

bundle-asan-debug *args:
    cd odin-bundler && odin run . -debug -sanitize:address -- {{ args }} && cd ..
