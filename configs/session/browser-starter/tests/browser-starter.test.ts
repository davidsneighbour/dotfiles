import assert from "node:assert/strict";
import { test } from "node:test";
import {
  ConfigError,
  DEFAULT_CONFIG_FILE,
  findBrowser,
  launchArguments,
  loadConfig,
  NUMBER_KEYS,
  pangoEscape,
  parseArguments,
  parseIniSection,
  parseStarterConfig,
  ROFI_CONFIG,
  renderMenuRows,
  resolvePalette,
  rofiArguments,
} from "../browser-starter.ts";

const palette = new Map([
  ["background", "#17191B"],
  ["foreground", "#D2D0CB"],
  ["cyan", "#8FA9B4"],
  ["red", "#FF7D6C"],
]);

function profile(
  overrides: Record<string, unknown> = {},
): Record<string, unknown> {
  return {
    label: "Main",
    directory: "Default",
    icon: "",
    colour: "cyan",
    ...overrides,
  };
}

test("the committed configuration is valid", () => {
  const config = loadConfig(DEFAULT_CONFIG_FILE);
  assert.ok(config.profiles.length > 0);
});

test("a minimal configuration gets defaults and resolved colours", () => {
  const config = parseStarterConfig(
    {
      profiles: [
        profile(),
        profile({ directory: "Profile 1", colour: undefined }),
      ],
    },
    palette,
  );
  assert.equal(config.profiles[0]?.colour, "#8FA9B4");
  assert.equal(config.profiles[0]?.font, "lucide");
  assert.equal(config.profiles[1]?.colour, "#D2D0CB");
});

test("invalid configurations are rejected with a clear error", () => {
  const cases: [unknown, RegExp][] = [
    [{ profiles: [] }, /at least one/],
    [{ profiles: [profile({ lable: "x" })] }, /unknown key "lable"/],
    [
      { bar: { timeout_seconds: 5 }, profiles: [profile()] },
      /unknown key "bar"/,
    ],
    [{ profiles: [profile({ label: "x".repeat(25) })] }, /1 to 24 characters/],
    [{ profiles: [profile({ label: "a\nb" })] }, /line breaks/],
    [
      { profiles: [profile({ directory: "../x" })] },
      /Chrome profile folder name/,
    ],
    [{ profiles: [profile(), profile({ label: "Two" })] }, /used twice/],
    [{ profiles: [profile({ colour: "teal" })] }, /palette name/],
    [{ profiles: [profile({ font: "emoji" })] }, /font must be one of/],
    [{ profiles: [profile({ icon: "abc" })] }, /one icon character/],
    [{ profiles: [profile({ icon: " " })] }, /one icon character/],
  ];
  for (const [document, message] of cases) {
    assert.throws(
      () => parseStarterConfig(document, palette),
      (error: unknown) => {
        assert.ok(error instanceof ConfigError);
        assert.match(error.message, message);
        return true;
      },
    );
  }
});

test("Polybar ini sections and palette references are read", () => {
  const ini =
    '[colours]\n; comment\nred = #FF7D6C\nprimary = ${colours.red}\nname = "quoted"\n[other]\nred = #000000\n';
  const raw = parseIniSection(ini, "colours");
  assert.equal(raw.get("name"), "quoted");
  const resolved = resolvePalette(raw);
  assert.equal(resolved.get("primary"), "#FF7D6C");
  assert.equal(resolved.has("name"), false);
});

test("menu rows show the icon, the number key, the label, and the Chrome name", () => {
  const config = parseStarterConfig(
    {
      profiles: [
        profile(),
        profile({ label: "A&B", directory: "Profile 1", font: "nerd" }),
      ],
    },
    palette,
  );
  const rows = renderMenuRows(
    config,
    new Map([
      ["Default", "Patrick"],
      ["Profile 1", "A&B"],
    ]),
  );
  assert.equal(
    rows[0],
    "<span font_family='lucide' size='large' foreground='#8FA9B4'></span>  <span alpha='60%'>1</span>  <b>Main</b>  <span alpha='60%'>Patrick</span>",
  );
  // Markup is escaped, and a Chrome name equal to the label is not repeated.
  assert.equal(
    rows[1],
    "<span font_family='Symbols Nerd Font Mono' size='large' foreground='#8FA9B4'></span>  <span alpha='60%'>2</span>  <b>A&amp;B</b>",
  );
});

test("rows after the tenth have no number key", () => {
  const profiles = Array.from({ length: 11 }, (_, index) =>
    profile({ directory: `Profile ${String(index)}` }),
  );
  const rows = renderMenuRows(parseStarterConfig({ profiles }, palette), null);
  assert.match(rows[9] ?? "", /<span alpha='60%'>0<\/span>/);
  assert.match(rows[10] ?? "", /<span alpha='60%'> <\/span>/);
});

test("pango escaping covers markup characters", () => {
  assert.equal(
    pangoEscape(`<a href="x">'&'</a>`),
    "&lt;a href=&quot;x&quot;&gt;&apos;&amp;&apos;&lt;/a&gt;",
  );
});

test("rofi uses the shared config, number keys, and the open key to cancel", () => {
  const argv = rofiArguments(6);
  const value = (flag: string): string | undefined =>
    argv[argv.indexOf(flag) + 1];
  assert.equal(value("-config"), ROFI_CONFIG);
  assert.equal(value("-format"), "i");
  assert.ok(argv.includes("-no-custom"));
  assert.ok(argv.includes("-markup-rows"));
  assert.equal(value("-kb-select-1"), "1");
  assert.equal(value("-kb-select-10"), "0");
  assert.equal(NUMBER_KEYS.length, 10);
  // Ctrl+Shift+Alt+B, the open key: rofi reads Shift+b as "B".
  assert.match(value("-kb-cancel") ?? "", /(?:^|,)Control\+Alt\+B(?:,|$)/);
  assert.match(value("-mesg") ?? "", /Press 1 to 6/);
  assert.match(value("-theme-str") ?? "", /^listview \{ lines: 6; \}/);
  assert.match(
    rofiArguments(1)[rofiArguments(1).indexOf("-mesg") + 1] ?? "",
    /Press 1 or Enter/,
  );
});

test("a profile starts through workspaces.py on a new workspace with its icon", () => {
  const config = parseStarterConfig(
    { profiles: [profile({ directory: "Profile 3" })] },
    palette,
  );
  const first = config.profiles[0];
  assert.ok(first !== undefined);
  assert.deepEqual(launchArguments(first, "/usr/bin/google-chrome-stable"), [
    "launch-command",
    "--icon",
    "",
    "--",
    "/usr/bin/google-chrome-stable",
    "--profile-directory=Profile 3",
  ]);
});

test("command line arguments are parsed", () => {
  assert.equal(parseArguments([]), "help");
  assert.equal(parseArguments(["--help"]), "help");
  assert.equal(parseArguments(["--url", "invalid", "--help"]), "help");
  const launch = parseArguments(["--launch", "Profile 3"]);
  assert.notEqual(launch, "help");
  if (launch !== "help") {
    assert.equal(launch.command, "launch");
    assert.equal(launch.directory, "Profile 3");
  }
  assert.throws(
    () => parseArguments(["--menu", "--check"]),
    /only one command/,
  );
  assert.throws(() => parseArguments(["--launch"]), /needs a value/);
  assert.throws(() => parseArguments(["--toggle"]), /unknown argument/);
});

test("non-interactive labels and URLs preserve argument boundaries", () => {
  const config = parseStarterConfig(
    { profiles: [profile({ label: "Poster", directory: "Profile 5" })] },
    palette,
  );
  const poster = findBrowser(config, "Poster");
  assert.equal(poster.directory, "Profile 5");
  assert.throws(() => findBrowser(config, "poster"), /exactly one/);
  assert.throws(
    () => findBrowser({ profiles: [poster, poster] }, "Poster"),
    /exactly one/,
  );
  const url = "https://example.com/?q=a%20b&x=$(false)";
  const options = parseArguments(["--browser", "Poster", "--url", url]);
  assert.notEqual(options, "help");
  if (options !== "help") assert.equal(options.url, url);
  assert.equal(launchArguments(poster, "chrome", url).at(-1), url);
  assert.throws(() => parseArguments(["--menu", "--url", url]), /requires/);
  assert.throws(
    () => parseArguments(["--browser", "Poster", "--launch", "Profile 5"]),
    /only one/,
  );
  assert.throws(
    () => parseArguments(["--browser", "Poster", "--url", "file:///tmp/x"]),
    /http/,
  );
});
