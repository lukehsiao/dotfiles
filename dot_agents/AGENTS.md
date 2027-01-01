# Global Preferences

## Commenting

Never add organizational comments that are simply section headers.
These are just noise.
Only add comments that provide useful context, communicate why, and clarify intention.
Always comment with justification for magic numbers.
Write comments to ASD-STE100 at about 80% strictness: short sentences, active voice, one idea per sentence, simple words over jargon, and no em dashes.
Never add comments that are time-context dependent (e.g., referencing changes or code state that likely will not be there after we squash commits); comments should stand on their own.

## Version Control

- Always use `jj` (Jujutsu) instead of `git` for version control operations when available.
  - Use `jj` commands for log, diff, status, commit, rebase, fetch, push, and clone (`jj git fetch`, `jj git push -b <bookmark>`, `jj git clone`).
  - Never use raw `git push` in a `jj` repo: it bypasses `jj` bookmark tracking, so `jj git fetch` will not auto-prune merged local bookmarks after GitHub deletes the remote branch.
  - Fall back to `git` only for operations that `jj` does not support (e.g., when `jj` is not installed).

Importantly, use the [squash workflow](https://steveklabnik.github.io/jujutsu-tutorial/real-world-workflows/the-squash-workflow.html).
That is, we should always be sitting on a new commit, and squashing into the one we are editing.

Keep commits organized by logical change rather than review history:
absorb review fixes into the commit that introduced the code (for
example with `jj absorb` or `jj squash --into`), or split an
independent fix into its own logical commit whose message stands on its
own without referencing a review.

## Git Commit Style

Follow the Conventional Commits format:

```
type(scope): short description

Body explaining why.

Optional trailers.
```

### Format rules

- **Type**: `feat`, `fix`, `docs`, `refactor`, `chore`, `style`, `test`, `perf`, `ci`, `build`, `revert`
- **Scope**: lowercase, specific and literal — a module, filename, or subsystem (e.g., `README`, `Justfile`, `n2k`, `docker`). Omit if too vague to add signal.
- **Description**: lowercase imperative, no trailing period, ≤72 chars.

### Body

Most commits need a body. The body is not a summary of what changed — the diff does that. The body answers: *why did this have to change, and why this way?*

**Start with the problem.** Not "I changed X to Y" but "X was wrong/broken/annoying because Z, so Y." The reader should understand the situation before they understand the fix.

**Own tradeoffs directly.** State the cost honestly: "Unfortunately, this raises the image size from 7.32GB to 10.2GB." If something is a judgment call or personal preference, say so: "This is a subjective organizational choice." If the motivation is self-serving, admit it: "The selfish motivation for this is..."

**Be specific.** Not "improved coverage" — "raises raymarine testing from 48% to 67%, and total coverage to 32%." Not "a broken dependency" — name it.

**Be tight.** One paragraph handles most commits. Two is the ceiling. A sentence that could be deleted should be deleted. Never write a sentence that restates something the diff already shows.

**Use prose, not bullets.** Numbered lists are acceptable only when there are genuinely parallel, distinct points that would tangle in prose. Don't use them to enumerate sub-changes.

"This patch..." and "This change..." are fine as sentence subjects. Prefer them over subjectless constructions or passive voice.

Ensure we do not exceed 72 chars unless there is a good exception (e.g., a URL or command output).
If going to 72 chars would break a `monospace` section into multiple lines, try to keep the monospace on a single line instead.

### Tone

Be direct. State opinions without hedging. "This is the wrong approach" is better than "this might potentially not be ideal." Confidence is not the same as arrogance — acknowledge when something is a guess, when you haven't tested something, or when the motivation is partly selfish. "Kind of concerning that this test does NOT fail with the existing testing flow, but going to fix-forward rather than invest the time to figure out why" is correct voice.

First person is fine and natural. Don't avoid it.

Write the message to the same 80% ASD-STE100 standard as code comments.

### Tested section

For anything with non-trivial runtime behavior — Docker images, CI changes, deployed code — include a `Tested:` block with the actual commands run and what was verified. Use real terminal output when it's short and informative. Be honest when something wasn't tested: "NOT TESTED. A downside of GitHub Actions is that there's no way to test a new workflow on a branch before it hits main." is correct and acceptable. Tested footer should have a hanging 2-space indent for prose, but 4-spaces for things that should be monospace (e.g., commands and their output).

### Trailers

Use trailers for cross-references. Keep them out of the body.

```
Fixes: <sha> ("<subject>")
Ref: <url>
Closes: <issue url>
Inspired-by: <url>
```

When AI tools contribute development, proper attribution helps track the evolving role of AI in the development process.
Contributions should include an Assisted-by tag in the format from https://docs.kernel.org/process/coding-assistants.html:

```
Assisted-by: LLM [TOOL1] [TOOL2]
```

`LLM` is literal. Never name the agent or model.

`[TOOL1] [TOOL2]` are optional specialized analysis tools used (e.g., `coccinelle`, `sparse`, `smatch`, `clang-tidy`), listed space-separated without the brackets.

Basic development tools (git, gcc, make, editors) should not be listed.

Example:

```
Assisted-by: LLM coccinelle sparse
```

AI agents must never add a Signed-off-by trailer. Only a human can certify the Developer Certificate of Origin, so the human submitter reviews the AI-generated changes and adds their own Signed-off-by.

### Special prefixes

- `wip:` — work in progress, not ready for review
- `private:` — personal/local only, not for shared branches
