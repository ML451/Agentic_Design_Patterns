# CLAUDE.md — Agentic Design Patterns

Companion code for *Agentic Design Patterns: A Hands-On Guide to Building Intelligent
Systems* by Antonio Gulli. Fork of the book's public repository, kept as a **read-only
reference library** — 61 notebooks under `notebooks/`, one or more per chapter, plus the
book PDF at the root.

This is study material, not a project. There is no package, no dependency manifest, no
tests and no CI. Nothing here is meant to be refactored into a library, and a PR that
"cleans up" the examples makes them stop matching the book they illustrate. Read from it,
port ideas out of it, and leave the examples as the book wrote them.

## The trap that will cost you a turn

**Only 11 of the 61 notebook files have an `.ipynb` extension. All 61 are Jupyter notebook
JSON.** The other 50 have no extension at all, or carry a misleading one:

```
notebooks/Chapter 4_ Reflection (Iterative Loop reflection)                    ← no extension, is a notebook
notebooks/Chapter 10_ Model Context Protocol (agent.py for MCP Filesystem Example)  ← ".py" in the name, is a notebook
notebooks/Chapter 5_ Tool Use (Executing Code).ipynb                           ← actually .ipynb
```

Consequences, all of which have a wrong-looking failure mode:

- **`*.ipynb` globs miss 80% of the repo.** A search that finds nothing here has almost
  certainly filtered by extension. Glob `notebooks/*` instead.
- **Notebook-aware tooling won't dispatch on these files** — extensionless files aren't
  recognised as notebooks, so they arrive as raw JSON. Read them as JSON, or parse the
  `cells[].source` arrays; don't conclude the file is malformed.
- **A name containing `.py` is still notebook JSON.** Three files do this. Don't try to run
  one as a Python script.

Verify before assuming: every file in `notebooks/` starts with `{"cells":`.

Filenames also contain spaces, parentheses, underscores standing in for colons
(`Chapter 7_ Multi-Agent Collaboration`), and duplicates prefixed `Copy of`. Quote every path.

## What the examples are built on

Not Anthropic. The frameworks here, by frequency: **Google ADK** (`google.adk.agents`,
`.sessions`, `.tools`, `.runners`), **LangChain** (`langchain_core`, `langchain_openai`,
`langchain_google_genai`), **CrewAI**, and direct **Gemini** (`google.genai`) and **OpenAI**
calls.

Two things follow:

- **Don't translate an example to the Claude API while answering a question about it.** The
  question is about the pattern as the book teaches it. If a Claude port is genuinely wanted,
  that's a new file, said out loud, not a silent substitution.
- Chapters cover the patterns in order: prompt chaining, routing, parallelization, reflection,
  tool use, planning, multi-agent collaboration, memory, adaptation, MCP, goal setting,
  human-in-the-loop, knowledge retrieval (RAG), inter-agent communication (A2A), reasoning
  techniques, guardrails, evaluation and monitoring, prioritization, exploration. Find the
  chapter by number in the filename — there is no index.

## Running anything

Every notebook expects API keys from the environment (`load_dotenv`, then
`OPENAI_API_KEY` / Google credentials) and installs its own dependencies inline. There is no
shared requirements file, so **check the notebook's own first cell** rather than assuming a
prepared environment. Nothing here is wired to run in CI, and no key of yours belongs in a
committed cell — clear outputs that leak one before committing.

## The PDF

`Agentic_Design_Patterns.pdf` is the copyrighted book. Cite it, reference a chapter, quote
briefly to answer a question — but never reproduce substantial passages into a file, an
issue, a PR body or another repository. The notebooks are the part meant to be reused.

## This is a fork

Upstream is the book's own repository. Check upstream before diverging: fixes to an example
generally belong there, not as a local patch that quietly desyncs this copy from the book.
