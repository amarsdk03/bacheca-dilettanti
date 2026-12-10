import type {NextRequest} from "next/server";

const heading = "Manutenzione in corso";
const page = `<!doctype html>
<html lang="it">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>${heading} | Bacheca Dilettanti</title>
  <link rel="icon" href="/favicon.ico">
  <style>
    :root {
      color-scheme: light dark;
      font-family: Inter, system-ui, sans-serif;
      background: light-dark(#f8fafc, #0f141d);
      color: light-dark(#101828, #edf2fa);
    }
    body {
      display: grid;
      place-items: center;
      box-sizing: border-box;
      min-height: 100vh;
      margin: 0;
      padding: 1rem;
    }
    main {
      box-sizing: border-box;
      width: min(100%, 32rem);
      padding: clamp(1.25rem, 5vw, 2rem);
      border: 1px solid light-dark(#e6eaf0, #2a3442);
      border-radius: .75rem;
      background: light-dark(#fff, #171e29);
    }
    img { display: block; width: 3rem; height: 3rem; object-fit: contain; }
    h1 { margin: 1rem 0 .5rem; font-size: clamp(1.5rem, 5vw, 2rem); }
    p { margin: 0; line-height: 1.5; color: light-dark(#475467, #a6b4c8); }
  </style>
</head>
<body>
  <main>
    <img src="/apple-touch-icon.png" alt="Bacheca Dilettanti" width="48" height="48">
    <h1>${heading}</h1>
    <p>Dashboard temporaneamente non disponibile, riprova più tardi.</p>
  </main>
</body>
</html>`;

const unavailable = JSON.stringify({status: "unavailable", code: "ADMIN_MAINTENANCE"});

export function adminMaintenanceResponse({method, nextUrl: {pathname}}: NextRequest) {
  const api = pathname === "/api" || pathname.startsWith("/api/");
  const read = method === "GET" || method === "HEAD";
  const json = api || !read;
  const body = json ? unavailable : page;

  return new Response(method === "HEAD" ? null : body, {
    status: 503,
    headers: {
      "Content-Type": json ? "application/json; charset=utf-8" : "text/html; charset=utf-8",
      "Cache-Control": "private, no-store",
      "X-Robots-Tag": "noindex, nofollow, noarchive",
    },
  });
}
