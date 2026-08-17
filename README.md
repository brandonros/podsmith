# podsmith

Fast in-cluster remote debugging + development

## Deploy

```bash
helm upgrade --install podsmith charts/podsmith -n podsmith --create-namespace --wait
```

First run installs vsdbg onto the PVC. Workspace, `bin/obj`, and the NuGet
cache live there too, so pod restarts are cheap.

## Use

- **F5** — syncs the source into the pod, builds there, launches under vsdbg.
  Breakpoints bind to your local files.
- **Run Task → shell** — bash in the pod.
- Forward port 5000 with the VS Code Kubernetes extension to reach the app.

## Attach

Attaching to an already-running process additionally needs the node relaxed,
because the container runs as uid 1000 and cannot hold `CAP_SYS_PTRACE`:

```bash
limactl shell k3s -- sudo sysctl -w kernel.yama.ptrace_scope=0
```

Does not survive a Lima reboot. Without it: `Unable to attach to CoreCLR`.
