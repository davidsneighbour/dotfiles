declare module "markdown-it" {
  export default class MarkdownIt {
    constructor(options?: { linkify?: boolean; typographer?: boolean });
    render(source: string): string;
  }
}
