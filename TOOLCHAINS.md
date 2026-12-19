# Toolchain setup

## Latest version (simplest)

When you add `rules_nu` to your `MODULE.bazel`, it picks the newest available
version automatically using `nu.latest()`:

```python
nu = use_extension("@rules_nu//nu:extensions.bzl", "nu")
nu.latest()
use_repo(nu, "nu_toolchains")
register_toolchains("@nu_toolchains//:all")
```

`nu.latest()` resolves to the latest Nushell release the first time it is
evaluated and records the version and archive hashes in `MODULE.bazel.lock`
(as module extension facts), so later builds are reproducible. The correct
binary for the host platform is fetched automatically.

To move to a newer release, remove the `//nu:extensions.bzl%nu` entry under
`facts` in `MODULE.bazel.lock` and run `bazel mod deps`.

## Pinned version

To lock to a specific Nushell release, use `nu.toolchain` with an explicit
version.

```python
bazel_dep(name = "rules_nu", version = "0.1.0")

nu = use_extension("@rules_nu//nu:extensions.bzl", "nu")
nu.toolchain(version = "0.114.0")
use_repo(nu, "nu_toolchains")
register_toolchains("@nu_toolchains//:all")
```

Any released version works; its hashes are fetched from the release's
`SHA256SUMS` and recorded in `MODULE.bazel.lock`.

## Multi-platform / remote execution

Both `nu.latest` and `nu.toolchain` default to the host platform. For builds
with heterogeneous execution platforms (e.g. mixed Linux and macOS remote
workers), add one tag per target platform:

```python
nu.latest()  # host platform
nu.latest(os = "linux",    arch = "x86_64")
nu.latest(os = "linux",    arch = "aarch64")
nu.latest(os = "mac os x", arch = "aarch64")
```

Or with an explicit pinned version:

```python
nu.toolchain(version = "0.114.0")  # host platform
nu.toolchain(version = "0.114.0", os = "linux",    arch = "x86_64")
nu.toolchain(version = "0.114.0", os = "linux",    arch = "aarch64")
nu.toolchain(version = "0.114.0", os = "mac os x", arch = "aarch64")
```

Each extra tag registers an additional toolchain in `@nu_toolchains`; Bazel
selects the interpreter for the same platform as the launcher. For a
standalone `nu_binary`, register the target platform. For a build tool such as
the binary run by `nu_genrule`, register the execution platform. To use a
`nu_binary` as a tool in a custom rule, set `cfg = "exec"` on the consuming
label attribute and omit `cfg` on the binary.

## Custom binary

To bring your own Nushell binary (e.g. a patched build), use `nu.url`.
The legacy `exec_compatible_with` argument describes where the interpreter can
run. It constrains the binary’s target platform.

```python
nu.url(
    name = "my_nu",
    url = "https://example.com/nu-custom.tar.gz",
    sha256 = "...",
    nu_path = "nu-custom/nu",
    exec_compatible_with = [
        "@platforms//os:linux",
        "@platforms//cpu:x86_64",
    ],
)
```
