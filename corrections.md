# Corrections: experimenting-with-skill-notations.md (body)

Covers the body down to `## Prior drafts`. Line numbers are as of 2026-12-06 and will drift as
you edit, so each item quotes the text.

## Broken or wrong

- [ ] L23 / L380 `[^cc-xml-for-agents]`: the URL says `anthropic.com/research/...`. The page is at
      `https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents`.
- [ ] L380: check that the `#structure-prompts-with-xml-tags` anchor exists on the
      best-practices page.
- [ ] L151 `test[^cc]`: the `[^cc]` definition was removed, so this shows as the literal text
      `[^cc]`. Delete the line.
- [ ] L11 `[^cc-@]`: an `@` in a footnote label may not render. Check the preview, or rename it
      to `[^cc-at]`.
- [ ] L50: the `subset` link goes to `data/raw`, which no longer exists (the data is now in
      `data/us/raw` and `data/au/raw`). The whole paragraph is superseded by L15 (see Duplicates).
- [ ] L15: the USA link goes to `data/us`, but the AU link goes to `data/au/raw`. For the two to
      match, link to `data/us/raw`.
- [ ] L15 + L379 `[^cc-weather-attribution]`: the AU observations are the Bureau of Meteorology's,
      distributed through NCEI's GHCN-Daily. The text implies they're NCEI's own. The repo's
      `data/README.md` says the Bureau licenses some content under CC BY 4.0, and the terms for
      these observations haven't been confirmed yet. The footnote still has placeholders
      ("request ... etc..", "Provide URL") and the typo "data uses" (should be "data used").
- [ ] L15 "the four notations I've used": the repo README lists five forms (`ds:{table}`,
      `:schema`, `:first`, `:first:{n}`, `ds:sql`). Either say five, or say how you count four.
- [ ] L77–88: the example `<notation>` block has no instruction line ("This is the data ds:… in
      the user's message refers to, already looked up. Your role is to evaluate it…"), which the
      README says every block carries. Either add the line or say it's trimmed.

## Typos and grammar

- [ ] L9 "programmeer" → "programmer"
- [ ] L11 "by using using a name" → "by using a name"
- [ ] L11 "each have different strategies" → "each has a different strategy"
- [ ] L15 "weather stations in Australian" → "in Australia"
- [ ] L15 "(skills, tools MCP, RAG)" → "(skills, tools, MCP, RAG)"
- [ ] L15 "sqlite" → "SQLite"
- [ ] L17 "an [ollama] mounted" → "an Ollama-hosted"
- [ ] L17 "round 80 tokens per second an my RTX-4090" → "around 80 tokens per second on my RTX 4090"
- [ ] L21 "very few standards and other loose ones" garbles the sentence. Maybe "very few
      standards, and those that exist are loose".
- [ ] L48 leading space before "I also think"; "LLMS" → "LLMs"
- [ ] L57 "noations" → "notations"; "setup a notation" → "set up a notation"
- [ ] L59 "would mean that could refer" → "would mean they could refer"
- [ ] L91 "precipitation of rainful" → "rainfall" (or just "average precipitation")
- [ ] L91 "an LLM that does not have the data within its embeddings": a model doesn't hold data
      in embeddings. "in its training data" or "in its weights".
- [ ] L105 "how a programming pattern." is unfinished; "This took me into" trails off
- [ ] L108 "determinisim" → "determinism"
- [ ] L111 "proving that that this works" → "proving that this works"
- [ ] L115 "before or during an LLM processes it" → "before or while an LLM processes it"
- [ ] L7 "stochasm" isn't a word. Keep it if it's deliberate; otherwise "stochasticity".

## Duplicates and order

- [ ] L48–52 repeat the intro (L13–17) in older wording. Merge anything you want to keep into the
      intro and delete the rest.
- [ ] L121–123 repeat the `@` prior-art point from L11.
- [ ] L93–101: the section outline doesn't match the actual headings (`The General Approach and
      The Results`, `Conclusion`, `Why I've found this interesting`, ...). Update it or remove it.
- [ ] L44: the Conclusion currently sits above most of the body (L48 onwards). Move it to the end.
- [ ] L57 opens with "Following the file example...", which reads oddly this far from the `@`
      paragraph.

## Scaffolding to remove or fill before publishing

- [ ] L27 `**Surface a clear, general example and show the results**`
- [ ] L55 `** Contrast with RAG comes later ... **` (the spaces inside `**` stop it rendering bold)
- [ ] L63 "`ds` is a *notation key* that is" is unfinished
- [ ] L106 "* It's" is unfinished
- [ ] L125 "RAG finds resemblances to a larger surface area ..."
- [ ] L145–149 "...", "(Pick this up tomorrow morning ..)", and a link with `(..)` as its URL
- [ ] L153–165: bare reference URLs (pi, Claude Code). Turn them into links or footnotes.
- [ ] L167–171: unfinished sentences (shopping list, "I've called the content address...",
      "outside of the model.")

## Accuracy against the results

- [ ] L141 says tools and MCP "are less reliable because they leave resolving the notation to the
      model". The data supports a narrower claim: they matched the skill on every non-error group
      and lost on errors (3–7% against 98%) and stale data (62–77% against 100%). Saying exactly
      where they lose is stronger than saying they're less reliable.
- [ ] L133: the formula `llm(prompt(f(x)))` leaves out the declaration. Consider
      `llm(prompt(D, x, f(x)))`, and add the tool/MCP forms
      (`llm(prompt(T, x, f(llm(prompt(T, x)))))`) where you contrast the patterns.
