---
name: vocab-manager
description: Add a word to this repository's Vale vocabulary or clean up the vocabulary when asked to add a word to Vale, add to the dictionary, or clean up the Vale vocabulary.
---

# Vale vocabulary

Work on `configs/workspace/vale/vocabularies/Local/accept.txt` in the dotfiles repository. Vale treats each non-comment line as a case-sensitive regular expression. Keep comments and existing expressions intact.

For an add request, add the word exactly as supplied, preserving case. Escape any special regular-expression characters needed to match the supplied word literally. If the exact entry already exists, report that instead of adding a duplicate. Do not broaden its case or add variants without being asked.

For a clean-up request, sort the non-empty vocabulary entries alphabetically without case sensitivity, using the original text as a tie-breaker. Keep the explanatory comment block at the top. Preserve each entry and its case, including regular expressions. Do not silently remove or rewrite duplicates, negations, or conflicting case variants. Report exact duplicates, case-only variants, apparent negations, and other suspicious entries. Treat possible overlaps between regular expressions as uncertain unless verified.
