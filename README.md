# podsmith

Fast in-cluster remote debugging + development for **any** C# project.

Your source stays local. A long-lived pod holds the workspace, the NuGet cache
and vsdbg on a PVC, so builds are warm and pod restarts are cheap. VS Code
drives the debugger over `kubectl exec` — breakpoints bind to your local files.

The tool knows nothing about your project. Point it at a directory and go.

## Install

Requires `kubectl`, `helm`, and a cluster you can exec into.

```bash
git clone <this repo> ~/src/podsmith
ln -s ~/src/podsmith/bin/podsmith /usr/local/bin/podsmith
```

The CLI finds its chart relative to its own real path, so symlinking is fine.

## Use

From any C# project directory:

```bash
cd ~/src/my-api
podsmith up        # install the dev pod, wait for vsdbg
podsmith vscode    # write .vscode/launch.json + tasks.json
```

Then hit **F5**. That syncs the source into the pod, builds it there, and
launches it under vsdbg.

```bash
podsmith build            # sync + dotnet build, errors rewritten to local paths
podsmith run              # sync + build + run
podsmith forward          # localhost:5000 -> the pod
podsmith shell            # bash in the pod
podsmith exec -- dotnet --info
podsmith logs
podsmith restart          # new pod, same volume
podsmith down             # keeps the volume; --purge deletes it
```

## Configuration

There is no config file. Every setting resolves as **flag > env var >
detected**, so an unconfigured project works and anything guessed wrong is one
flag away:

```bash
podsmith config           # print the fully resolved settings, detect nothing else
```

| Setting | Flag | Env | Default |
| --- | --- | --- | --- |
| project root | `-d, --dir` | `PODSMITH_DIR` | `$PWD` |
| release + pod name | `-n, --name` | `PODSMITH_NAME` | dir basename, DNS-sanitized |
| namespace | `-N, --namespace` | `PODSMITH_NAMESPACE` | same as name |
| project file | `-p, --project` | `PODSMITH_PROJECT` | the only `.csproj` found |
| assembly | `--assembly` | `PODSMITH_ASSEMBLY` | `<AssemblyName>`, else file name |
| framework | `--tfm` | `PODSMITH_TFM` | `<TargetFramework>` from the csproj |
| configuration | `--config` | `PODSMITH_CONFIG` | `Debug` |
| app port | `--port` | `PODSMITH_PORT` | `5000` |
| path in pod | `--workspace` | `PODSMITH_WORKSPACE` | `/workspaces/<name>` |
| image / tag | `--image`, `--image-tag` | `PODSMITH_IMAGE`, `PODSMITH_IMAGE_TAG` | devcontainers/dotnet, tag from tfm |
| chart | `--chart` | `PODSMITH_CHART` | `charts/podsmith` beside the CLI |
| kube context | `--context` | `PODSMITH_CONTEXT` | current context |

The `.csproj` is found by shallow glob first, then a `bin`/`obj`/`.git`-pruned
walk. Two or more matches is an error telling you to pass `--project`.

Anything after `--` is passed through — to `helm upgrade` for `up`, to the app
for `run`, to the command for `exec`:

```bash
podsmith up -- --set resources.limits.memory=8Gi
podsmith run -- --urls http://0.0.0.0:8080
```

Several projects can share a cluster; each gets its own name, namespace,
volume and workspace path.

Sync is additive — it copies files in and never deletes. A file you removed
locally lingers in the pod until `podsmith exec -- rm ...` or a
`podsmith down --purge`.

## How it hangs together

- **`charts/podsmith`** — a StatefulSet of one, a PVC, and a ConfigMap
  entrypoint that installs vsdbg on first boot. Fully generic: the CLI passes
  `fullnameOverride`, `workspace.path`, `service.port` and `image.tag` at
  install time. `helm install` with no `--set` also works and derives
  everything from the release name.
- **`bin/podsmith`** — one bash file. Resolves settings, syncs over
  `tar | kubectl exec`, and generates VS Code config.
- **`examples/hello-api`** — a minimal ASP.NET app to smoke-test the tool.

Only the container name (`podsmith`) is fixed, because every `kubectl` call
must pass `-c` explicitly: without it kubectl writes `Defaulted container` to
stderr and the C# extension reports it as a pipe program error.

## Attach

Attaching to an already-running process additionally needs the node relaxed,
because the container runs as uid 1000 and cannot hold `CAP_SYS_PTRACE`:

```bash
limactl shell k3s -- sudo sysctl -w kernel.yama.ptrace_scope=0
```

Does not survive a Lima reboot. Without it: `Unable to attach to CoreCLR`.
Launch (F5) is unaffected — vsdbg forks the target, and yama always permits
tracing your own descendants.
