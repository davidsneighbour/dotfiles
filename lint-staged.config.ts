/**
 * @filename: lint-staged.config.ts
 * @type {import("lint-staged").Configuration}
 */
import { existsSync, readFileSync } from "node:fs";

// Skills that `npx skills` installs are recorded in skills-lock.json. Their
// text comes from upstream and `npx skills update` replaces it, so Vale does
// not check them.
const vendoredSkillDirs: string[] = existsSync("skills-lock.json")
  ? Object.keys(
      (
        JSON.parse(readFileSync("skills-lock.json", "utf8")) as {
          skills?: Record<string, unknown>;
        }
      ).skills ?? {},
    ).map((name) => `/.agents/skills/${name}/`)
  : [];

const quote = (files: string[]): string =>
  files.map((file) => `"${file}"`).join(" ");

export default {
  "*.{json,jsonc}": ["biome check --write --staged --no-errors-on-unmatched"],
  ".github/workflows/**/*.y(a?)ml": ["zizmor --no-exit-codes --fix"],
  "package-lock.json": [
    "lockfile-lint --path package-lock.json --validate-https --allowed-hosts npm",
  ],
  "*.{ts,tsx,(m|c)js,jsx}": [
    "biome check --write --staged --no-errors-on-unmatched",
  ],
  "*.y(a?)ml": ["yamllint -c .yamllint.yml"],
  "*.{bash,cjs,js,json,jsonc,mjs,sh,toml,ts,yaml,yml}": [
    "node --experimental-strip-types scripts/lint-log-filenames.ts",
  ],
  "*.{scss,css}": ["stylelint --fix"],
  // The main repository image stays byte-for-byte original: the
  // dnb-repoimage skill crops the optimised header images from it.
  "*.{png,jpeg,jpg,gif,svg}": (files: string[]) => {
    const optimisable = files.filter(
      (file) => !file.endsWith("/.github/images/mainrepo.jpg"),
    );
    return optimisable.length > 0
      ? [
          `sharp-lint-staged ${optimisable.map((file) => `"${file}"`).join(" ")}`,
        ]
      : [];
  },
  // Vale fails only for errors on the changed lines of the staged files.
  "!(CHANGELOG)**/*.{md,markdown}": (files: string[]) => {
    const ownFiles = files.filter(
      (file) => !vendoredSkillDirs.some((dir) => file.includes(dir)),
    );
    return [
      `markdownlint-cli2 --config node_modules/@dnbhq/markdownlint-config/.markdownlint-cli2.jsonc --no-globs ${quote(files)}`,
      ...(ownFiles.length > 0
        ? [
            `node --experimental-strip-types scripts/lint-vale.ts ${quote(ownFiles)}`,
          ]
        : []),
    ];
  },
  "{.commitlintrc.ts,.release-it.ts,lint-staged.config.ts}": (
    files: string[],
  ) => [
    `tsc-files -p tsconfig.config.json --noEmit --pretty ${files.join(" ")}`,
  ],
  "scripts/**/*.ts": (files: string[]) => [
    `tsc-files -p tsconfig.scripts.json --noEmit --pretty ${files.join(" ")}`,
  ],
  "bashrc/helpers/**/*.ts": (files: string[]) => [
    `tsc-files -p tsconfig.bash-helpers.json --noEmit --pretty ${files.join(" ")}`,
  ],
  // Scan every staged file, also dotfiles and files without an extension.
  // Secretlint skips files that match .gitignore, even staged ones, by default.
  "*": ["dnb-secretlint --no-glob --no-gitignore --maskSecrets"],
  "*.jsonnet": ["jsonnetfmt -i"],
};
