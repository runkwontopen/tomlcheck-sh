# tomlcheck-sh

Validate TOML configuration files and report duplicate keys before a cron job reload. The checker is a small Bash tool with no runtime dependencies beyond a POSIX shell.

## Run

```sh
bin/tomlcheck tests/fixtures/valid.toml
```

Exit status is `0` for clean files and `1` when duplicate keys or basic syntax problems are found.

## Tests

```sh
tests/run.sh
```
