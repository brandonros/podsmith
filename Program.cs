var builder = WebApplication.CreateBuilder(args);

var app = builder.Build();

app.MapGet("/", () =>
{
    var message = "Hello, world!";
    var greeting = new Greeting(message);
    return greeting;
});

app.MapGet("/hello/{name}", (string name) =>
{
    var trimmed = name.Trim();
    var message = $"Hello, {trimmed}!";
    var greeting = new Greeting(message);
    return greeting;
});

app.MapGet("/healthz", () =>
{
    var uptime = Environment.TickCount64;
    var payload = new { status = "ok", uptimeMs = uptime };
    return Results.Ok(payload);
});

app.Run();
