/**
 * @filename: lint-staged.config.ts
 * @type {import("lint-staged").Configuration}
 */
export default {
  "*.{json,jsonc}": ["biome check --write --staged"],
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
  "!(CHANGELOG)**/*.{md,markdown}": [
    "markdownlint-cli2 --config node_modules/@dnbhq/markdownlint-config/.markdownlint-cli2.jsonc --no-globs",
    "node --experimental-strip-types scripts/lint-vale.ts",
  ],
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
  "**/*.*": ["secretlint --no-glob"],
  "*.jsonnet": ["jsonnetfmt -i"],
  "configs/session/applications/**": () => [
    "find configs/session/applications -maxdepth 1 -type f -print -exec false {} +",
  ],
};
