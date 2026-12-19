load("@hermetic_launcher//launcher:lib.bzl", "launcher")
load("//nu/private:providers.bzl", "NuInfo")
load("//nu/toolchains:defs.bzl", "NUSHELL_TOOLCHAIN_TYPE")

def _nu_binary_impl(ctx):
    if ctx.attr.cfg == "exec":
        fail('nu_binary no longer supports cfg = "exec". Set cfg = "exec" on the consuming label attribute instead.', attr = "cfg")

    nu = ctx.toolchains[NUSHELL_TOOLCHAIN_TYPE].nu
    exe = ctx.actions.declare_file(ctx.label.name)
    data_inputs = [dep[DefaultInfo].files for dep in ctx.attr.data]
    module_inputs = [dep[NuInfo].data for dep in ctx.attr.deps]
    inputs = [nu, ctx.file.main, ctx.file._config, ctx.file._env_config]
    runfiles = ctx.runfiles(
        files = inputs,
        transitive_files = depset(
            transitive = data_inputs + module_inputs,
        ),
    )
    runfiles = runfiles.merge_all(
        [dep[NuInfo].runfiles for dep in ctx.attr.deps] +
        [tool[DefaultInfo].default_runfiles for tool in ctx.attr.tools],
    )

    (launcher.entrypoint(nu)
        .embedded_args("--env-config")
        .runfiles(ctx.file._env_config)
        .embedded_args("--config")
        .runfiles(ctx.file._config)
        .embedded_args()
        .runfiles(ctx.file.main)
        .compile(ctx, output_file = exe))

    return [
        DefaultInfo(
            executable = exe,
            runfiles = runfiles,
        ),
    ]

nu_binary = rule(
    implementation = _nu_binary_impl,
    attrs = {
        "main": attr.label(
            doc = "The main nushell script to execute",
            allow_single_file = [".nu"],
            mandatory = True,
        ),
        "deps": attr.label_list(
            doc = "Nushell module dependencies",
            providers = [NuInfo],
        ),
        "data": attr.label_list(
            doc = "Additional data files to include in the runfiles",
            allow_files = True,
        ),
        "tools": attr.label_list(
            doc = "Executable targets that the script can call.",
        ),
        "_env_config": attr.label(
            doc = "Nushell env.nu file",
            allow_single_file = [".nu"],
            mandatory = False,
            default = "//nu/private:env.nu",
        ),
        "_config": attr.label(
            doc = "Nushell config.nu file",
            allow_single_file = [".nu"],
            mandatory = False,
            default = "//nu/private:config.nu",
        ),
        "cfg": attr.string(
            doc = "Deprecated. Only `target` is supported. For build tools, set `cfg = \"exec\"` on the consuming label attribute.",
            default = "target",
            values = ["target", "exec"],
        ),
    },
    executable = True,
    toolchains = [
        NUSHELL_TOOLCHAIN_TYPE,
        launcher.finalizer_toolchain_type,
        launcher.template_toolchain_type,
    ],
)
