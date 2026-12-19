load("@hermetic_launcher//launcher:lib.bzl", "launcher")

def _wrapped_binary_impl(ctx):
    binary = ctx.executable.binary
    test_binary = ctx.actions.declare_file(ctx.label.name)
    entrypoint = launcher.entrypoint(binary)
    inputs = []
    if ctx.file.input:
        entrypoint = (
            entrypoint
                .runfiles(ctx.file.input)
                .embedded_args(launcher.to_rlocation_path(ctx.file.input))
        )
        inputs.append(ctx.file.input)

    entrypoint.compile(ctx, output_file = test_binary)

    runfiles = ctx.runfiles(
        files = inputs,
    )
    runfiles = runfiles.merge(ctx.attr.binary[DefaultInfo].default_runfiles)

    return [
        DefaultInfo(
            executable = test_binary,
            runfiles = runfiles,
        ),
    ]

_wrapped_binary = rule(
    implementation = _wrapped_binary_impl,
    executable = True,
    attrs = {
        "binary": attr.label(executable = True, cfg = "target"),
        "input": attr.label(
            allow_single_file = True,
            doc = """
            A file to pass as input to the binary as both a runfiles-resolved
            (via the hermetic launcher) and a non-runfiles-resolved path
            """,
        ),
    },
    toolchains = [
        launcher.finalizer_toolchain_type,
        launcher.template_toolchain_type,
    ],
)

# The wrapper runs on the test worker. Transition the whole wrapper so its
# launcher and the binary it invokes are built for the same platform.
def _wrapped_binary_test_impl(ctx):
    exe = ctx.actions.declare_file(ctx.label.name)
    ctx.actions.symlink(output = exe, target_file = ctx.executable.wrapper, is_executable = True)
    return [DefaultInfo(
        executable = exe,
        runfiles = ctx.attr.wrapper[DefaultInfo].default_runfiles,
    )]

_wrapped_binary_test = rule(
    implementation = _wrapped_binary_test_impl,
    test = True,
    attrs = {
        "wrapper": attr.label(executable = True, cfg = "exec", mandatory = True),
    },
)

def wrapped_binary_test(name, binary, input = None):
    _wrapped_binary(
        name = name + "_wrapper",
        binary = binary,
        input = input,
        testonly = True,
    )
    _wrapped_binary_test(
        name = name,
        wrapper = ":" + name + "_wrapper",
    )
