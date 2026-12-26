#!/bin/bash -eu
for fuzzer in fuzz/fuzz_*.py; do
  name=$(basename "$fuzzer" .py)
  compile_python_fuzzer "$fuzzer" --paths scripts
  corpus="fuzz/corpus/${name#fuzz_}"
  if [ -d "$corpus" ]; then
    zip -q -j "$OUT/${name}_seed_corpus.zip" "$corpus"/*
  fi
done
