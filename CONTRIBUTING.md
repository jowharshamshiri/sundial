# Working on sundial

| Folder | Holds |
|---|---|
| `rack.toml.wstemplate` | The can's name, toolchain, description and needs. Each commit writes `rack.toml` from it, with the commit's version: change this file, not `rack.toml` |
| `rack.toml` | The can's manifest. `rack lock` writes `MODULE.bazel` and `BUILD.bazel` from it |
| `src/`, `specs/`, `proofs/` | The can's source, what its contracts say, and their proofs |
| `conformance/` | The comparison with ICU |
| `limits/` | A crate that proves that it only allocates, and calls every public function of sundial |
| `tools/` | `bazel.sh`, which builds those programs from this repository, and `mutants.sh`, which breaks the can in many places and checks that a test finds each defect |

You need rack, the project tool of RattleRack, and its toolchain 0.33.440. Before a change is done:

```sh
rack lock && rack test        # every proof, and the tests
conformance/run.sh            # ICU's answers
(cd limits && ../tools/bazel.sh build //:limits)   # callers can prove their limits
tools/mutants.sh /tmp/sundial-mutants              # the tests find defects
```

The can holds the first three rows, `README.md` and `LICENSE`: `rack can list` shows what is in it.
