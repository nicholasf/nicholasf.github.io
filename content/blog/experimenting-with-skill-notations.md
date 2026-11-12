+++
date = '2026-11-08T18:52:04+11:00'
draft = true
title = 'Experimenting With Skill Notations'
+++

I've been exploring the use of notations when communicating with LLMs. In my case, it's using a notation that an LLM skill can resolve to point to an expanded form, so it functions like an address or a URL. It's been useful for getting things done (trademark attached) but it's also led me to think more about how agent-harnesses and LLMs interopate via context passing. I think it's an interesting topic generally with AI as it becomes about wanting to pin meaning to a collection of symbols. I've used it to solve some problems in my agentic coding at home. I'll probably start adopting them in my practice in my current contract (it would require sharing a convention with a larger group). But, more generally, it's helped me engage with topics like prefix-caching and agent-harness context generation. It's made me engage with the idea of NLP within programs and how text is passed across program borders.

The TL/DR of this, for those who want to quickly understand the technique, is that you can build a

for LLMs in my skills, . I think it's interesting from a few points of views

"Skill notations" allow you to specify the conversion of a shorthand in a message to an expanded form at an early stage in the agent loop. They are a term I've made up. MCP URLs exist and have some similarity but I haven't otherwise been able to find anything else that specified them. I'll talk through the specific of them now and then, afterward, explain how I tested them. I have two examples in my existing skills [topology-skill](https://github.com/nicholasf/topology-skill) and [track-tasks-skill](https://github.com/nicholasf/track-tasks-skill).

## TL/DR - One small string fragmented is mapped to a larger one and appended somewhere in the context

You can position a loose programming contract in the steps that run before an agent-harness sends a context to a model that will discover notations in your messages and expand them to a fuller form stored later in the context, without breaking prefix caching.

When your agent-harness starts up (begins its session) and loads a skill, it loads its frontmatter,

1. Register a _notation-key_ in the metadata of a skill's frontmatter.
2. You will need two scripts that fit into your agent-harness' lifecycle appropriately and, then, another script that installs them so your agent-harness knows to use them. I have examples for both pi and Claude.

The first script ensures that, at the start of a session, the _notation-key_ is written into the context. In Claude Code that is ... and in pi it is ...
The second script, a resolver, processes each prompt that is sent to a model and, before it is sent, scans all text for the notation key and its _payload_ data, it then resolves the notation into an _expanded form_ which is included in the context and sent to the model.

So, I can start a session and write "Please _^top:start-pond-qwen_" then, depending on the agent-harness I am using, the resolver script is called with the _start-pond-qwen_ argument, which can be mapped to whatever values you want. In this case, it expands to

```
<skill-notation skill="topology">
    <notation>^top:start-pond-qwen</notation>
    <expanded>
      Playbook start-pond-qwen. Warm qwen3.8-27b into memory on pond's Ollama server (60m keep-alive).
      Aliases: "start qwen on pond", "wake pond up". Hosts: pond.
      Run with: PYTHONPATH="${SKILLS_HOME:-$HOME/.agents/skills}/topology-skill/src" python3 -m topology.cli run "start qwen on pond"
    </expanded>
  </skill-notation>
```

Note - the XML format is following an [Anthropic suggestion](...). As we'll see, the expanded text can be placed in different locations in the structure of the context depending on the agent-harness.
Also note - the caret symbol, as a sigil, is optional but I use it for two reasons..

3. Your model will then be able to relate the instance of the notation with the expanded form.

## Usefulness

I think this small scripting stage to augment data in a message you are about to send to a model is a surprisingly handy skill. It just allows you to program a semantic into the prompt that can reliably be expanded. Once I had thought of it I realised that it could be used in a lot of circumstances where an agent is using a skill and needs to resolve information reliably in a programmatic sense, to a dataset, a query, etc..

With that said, there are certain limitations to working in this space ...

- most agent-harness' impose time restrictions on scripts that are running within their loop, so you need to be mindful of your resolver script being timely
- error handling is not explicit and these scripts are generally meant to fail silently, so logging would become important

It can all be done in a way that respects the prefix-cache. Here are the specifics.

## Building and ensuring the prefix cache is respected

## Summary

idea - programming harnesses for resolving complex data is interesting ... this is just a series of scripts and a run-order but having programmable harnesses that sit between an application layer and a model is an interesting area for programming.

## Notes: other programmable harnesses

Checked via web search on 2026-11-10, mostly third-party guides and forum posts. Verify against official docs before publishing.

Can add context on every prompt (the resolver works):

- Claude Code: `UserPromptSubmit` hook returning `hookSpecificOutput.additionalContext`. Added as a trailing system message.
- pi: `before_agent_start` in a TypeScript extension.
- Gemini CLI: `BeforeAgent` hook (runs after prompt submit, before planning), returns `hookSpecificOutput.additionalContext`, configured in `.gemini/settings.json`. Reportedly since v0.26. [reference](https://geminicli.com/docs/hooks/reference/), [writing hooks](https://geminicli.com/docs/hooks/writing-hooks)
- Codex CLI: `UserPromptSubmit` hook; stdout or `additionalContext` is added, reportedly as a developer message. Experimental behind `codex_hooks = true`, reportedly GA around May 2026. [deep dive](https://codex.danielvaughan.com/2026/03/26/codex-cli-hooks-deep-dive), [after GA](https://codex.danielvaughan.com/2026/05/25/codex-cli-hooks-after-ga-event-model-trust-verification-production-patterns/)
- OpenCode: JS/TS plugins, closest to pi. `chat.message` can edit message parts; `experimental.chat.system.transform` changes the system prompt (avoid for prefix caching). [plugin API](https://www.mintlify.com/anomalyco/opencode/sdk/plugin-api), [hooks tutorial](https://learnopencode.com/en/5-advanced/12c-hooks)

Session start only (the legend works, the resolver doesn't):

- Cursor: `sessionStart` can add context; `beforeSubmitPrompt` can't yet. There's an open request for `additional_context`, and a bug report that a rewritten prompt is dropped. [request](https://forum.cursor.com/t/add-additional-context-to-beforesubmitprompt-hook-output/157231), [bug](https://forum.cursor.com/t/bug-beforesubmitprompt-hook-updated-input-is-silently-stripped-modified-prompt-never-reaches-the-model/158883)

Prior art for the shorthand itself, built into the harness rather than declared by a skill:

- `@file` in Claude Code, `#file` and chat variables in Copilot, Continue's `@` context providers (custom code that resolves a mention into context).

Comparison: [hook systems in Gemini CLI, Claude Code and Codex CLI](https://lilting.ch/en/articles/gemini-cli-hooks-research)

Placement differs per harness (system message, developer message, or a message you control), which ties into the prefix-cache section: the replay test should carry over to any harness that can fork a session.

## Notes: harnesses you can program as live state

The idea: a harness that runs as a long-lived process holding session state, which your own code can drive or inject into directly rather than going through the chat input. The notation hook is a small case of this (a program writing into the context). Unverified, from memory; check details before quoting.

Programmatically drivable harnesses:

- pi: `--mode rpc` is a long-running process taking JSON commands (`prompt`, steering and follow-up messages) and streaming events back. The extension API can, I believe, also add custom messages and session entries, not only react to hooks.
- OpenCode: runs as a server (`opencode serve`) with an HTTP API and JS SDK. You can post parts into a session with `noReply: true`, adding context without starting a model turn. Closest to "push state in, let the user's next prompt see it".
- Claude Agent SDK: streaming input mode keeps the session open and feeds it messages from code, alongside in-process hooks and custom tools. Claude Code does the same with `--input-format stream-json` (used by the prefix-cache harness).
- Codex app-server: a JSON-RPC protocol the IDE integrations use to drive threads and turns.
- Agent Client Protocol (ACP): started by Zed, a JSON-RPC protocol for a client to drive an agent. Supported by Gemini CLI, Claude Code (via an adapter) and others. It defines how a client drives an agent, not how it injects state into the agent's context.

Closest to live state as a first-class idea:

- Letta (formerly MemGPT): memory blocks are labelled strings always compiled into the context window. Your code can read and write them through the API at any time, and the agent can edit them too.

Difference from notations: these push state in from a program whenever it likes; a notation is pulled in by the person writing the prompt, and resolved at prompt time.

Prefix-cache angle: anything inserted before the latest messages invalidates the cache from that point. Letta's memory blocks sit in the system prompt, so every edit costs a cache miss. OpenCode's `noReply` parts are appended after the existing messages, so the cache before them is kept.
