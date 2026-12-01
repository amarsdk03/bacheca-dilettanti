// Next's Google Fonts test hook. Use installed fonts for the local UI checks.
module.exports = new Proxy({}, {
  get(_, url) {
    if (typeof url !== "string" || !url.startsWith("https://fonts.googleapis.com/")) return;
    const family = new URL(url).searchParams.get("family")?.split(":")[0];
    if (!["Roboto", "Roboto Mono", "Inter", "Lato", "Oswald"].includes(family)) return;
    const local = family === "Roboto Mono" ? "Consolas" : "Arial";
    return `@font-face { font-family: '${family}'; src: local('${local}'); font-weight: 100 900; }`;
  },
});
