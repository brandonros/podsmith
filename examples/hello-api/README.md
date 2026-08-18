# hello-api

A minimal ASP.NET Core app used to smoke-test podsmith end to end. Nothing
here is special: it is just a normal C# project that the tool discovers.

```bash
cd examples/hello-api
podsmith up
podsmith vscode     # regenerates the committed .vscode/ files
podsmith build
podsmith forward &
curl localhost:5000/hello/world
```

The pod is named `hello-api-0` in namespace `hello-api`, both derived from this
directory's name. `podsmith config` shows everything that was detected.

The `.vscode/` directory is generated output, committed so you can see what
`podsmith vscode` produces without running it.
