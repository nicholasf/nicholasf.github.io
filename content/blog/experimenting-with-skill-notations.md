+++
date = '2026-11-08T18:52:04+11:00'
draft = true
title = 'Notations - a Verification of a Context Injection Pattern Using a Local LLM'
+++

I've been experimenting with a form of context injection that sets **notations** into user prompts for later expansion and eventual inference in the receiving LLM. It's turned into a context engineering experiment over a few weekends. Like everyone, I've been building fundamentals for applying LLMs to problems in the last 18 months. This particular problem has been interesting as it's involved posing a programming approach against the stochasm of integrated models which, in turn, has opened up context engineering, agent harnesses, verification and helped me reinforce some opinions about using LLMs.

First, for a definition, by "context injection" I mean an intermediary program adding content to the context, the document passed between a user and an LLM, so that the LLM can infer things from it. This is not the same thing as [prompt injection](https://en.wikipedia.org/wiki/Prompt_injection), although one can be used to perform the other. RAG is a clear example: an AI layer between the user and the LLM finds content in a prepared datastore that is similar to the whole prompt, and adds it to the context. 

I'm using "notation" to describe a shorthand or content address or something close to a URI that is predefined by a programmer and converted into an expanded form later in the lifecycle of handing something to a model. Unlike RAG, the intermediary program only pays attention to a specific term in the prompt, the conversion is not necessarily done by AI and the data is resolved at the moment of processing. 

I think these are useful differences. If it's a small pattern I've learnt a lot by dwelling here and pulling apart its different combinations. 

It has prior art. For example, when we use an "@" symbol in our prompts and resolve them to local filepaths, we are using a notation that maps a file's contents into an LLM, though by using using a name for it as a pattern I have put some more formality into it. I use two agent-harnesses in this exercise - [pi](https://pi.dev/) and [Claude Code](https://claude.com/product/claude-code) - and each have different strategies for resolving a filepath led by an "@" in their context[^cc-@]. My approach is the same as that set by Claude Code - situate a "transformation" from a notation to its expanded form in the context before it is sent to the LLM. 

The difference to the @ example lies in that this is an extensible pattern that can be built in programming layers outside of the agent-harness itself. I've implemented it as a [skill](https://github.com/nicholasf/notations-in-prompts/tree/main/dataset/skill), [tool](https://github.com/nicholasf/notations-in-prompts/tree/main/dataset/tool), [MCP](https://github.com/nicholasf/notations-in-prompts/tree/main/dataset/mcp) and, in a way that is possibly unfair, [RAG](https://github.com/nicholasf/notations-in-prompts/tree/main/dataset/rag). You'd use this pattern to fit requirements similar to RAG but with requirements that would either want to access data that is closer to real-time or with better determinacy for referring to particular pieces of data. 

To prove this, I've built an example implementation at [notations-in-prompts](https://github.com/nicholasf/notations-in-prompts) which uses data from weather stations in Australia (February, 2026) and the USA (February, 2019) available at the [National Centers for Environmental Information](https://www.ncei.noaa.gov/)[^cc-weather-attribution]. The [SUMMARY.md](https://github.com/nicholasf/notations-in-prompts/blob/main/SUMMARY.md) contains a high level overview of everything - the four notations I've used, the four different programming methods (skills, tools MCP, RAG), the datasets and the evals. All data has been converted into CSV form ([AU](https://github.com/nicholasf/notations-in-prompts/tree/main/data/au/raw), [USA](https://github.com/nicholasf/notations-in-prompts/tree/main/data/us)) and is loaded into an sqlite database. 

One aspect of context engineering (or anything in applied AI) currently is that standards are currently emerging. Agent-harness creates differently structured contexts and have different ways of solving common problems - as we'll see particularly for skills. Then, each model has its own way of inferring meaning from the received context. So this brings about the importance of proving that something works, when building something between them, which is the other half of the effort behind this exercise. 

An "eval" is a criteria for testing whether a piece of context engineering is working to its intended effect (my definition - there might be better ones). There are five in this project, which I go into below. All [evals](https://github.com/nicholasf/notations-in-prompts/blob/main/SUMMARY.md#the-evals) have been run against an [Ollama](https://ollama.com/) mounted [qwen3.8-27B](https://huggingface.co/Qwen/Qwen3.8-27B) in my home lab, where I get round 80 tokens per second an my RTX-4090, which took approximately 60 hours of processing time. 

Just follow [these steps](https://github.com/nicholasf/notations-in-prompts#test-your-own-model) If you want to prove that it works for your own model.

For the evals, I have had Claude generate them in plain Python. They represent testing the notation across different sized contexts, beginning simply with a one-turn conversation and then, later, enlarging to 10, 25 and 50 turn based conversations. The evals represent different things to consider when understanding if the pattern is effective. Then I've done it for the different implementation types that can be used for notations - skills, tools, MCP - and, finally, constrasted it to running via RAG. So, for those permutations (eval to case to turn sizes for each implementation pattern), there were roughly 21k "runs" to build the results table you'll find at the bottom of this blog. The [AU and US datasets](https://github.com/nicholasf/notations-in-prompts/tree/main/results) each had 10.5k results which I recorded in [JSON Line](https://jsonlines.org/) files for later analysis using Claude Code Opus 5.5.

The basic building block was an early implementation of notations I did in two of my skills - [topology-skill](https://github.com/nicholasf/topology-skill/blob/main/src/topology/resolve_notation.py) and [track-tasks-skill](https://github.com/nicholasf/track-tasks-skill/blob/main/scripts/notation.py). I developed them naively, then thought they were a useful pattern that I wanted to explore and then I built the example [implementation](https://github.com/nicholasf/notations-in-prompts) which had to become more rigorous to prove that the pattern actually worked.

So, yes, on the peculiarity of context engineering, this project really has been about reasoning that a particular programming shape would work across a number of layers and then having to run an exhaustive number of tests to prove that an LLM will react as hoped. There is no label on the tin that I know of that guarantees that using a particular input pattern with an LLM will certainly give you what you want. You have to test it with something like evals.

Fundamentally, this problem is about the transmission and reception of meaning, which is interesting on a number of levels. Pragmatically, considering the different data processing sequences that each agent-harness uses for the skill, tools and MCP patterns has been key. 

## The General Pattern With An Example

The pattern is to define a notation that can be picked up in a programming loop somewhere between the agent-harness and the LLM so it is converted into an expanded form. Somewhere because diffeent skills, tools and MCP have different sequences. I am going to explain everything using the skills based approach, as that is what the strongest implementation pattern to use, as we'll see later. 

The [example project defines four notations](https://github.com/nicholasf/notations-in-prompts/blob/main/SUMMARY.md#the-four-notations). I am using third here as a working example:

| Notation | Parameters | Gives | Example |
|---|---|---|---|
| `ds:{table}:first:{n}` | `{table}`; `{n}`: optional, a count from 1 to 20, default 5 | The first n rows, in table order, and the table's row count | `ds:observations:first` (5 rows), `ds:observations:first:8` |

Where a notation fits a **notation-key:payload** pattern. The notation-key is what lets a program notice it in the context to do something with it. The **payload** is just data picked up after the notation-key as an input string that the resolver layer can use. In the above I've chosen `ds` for dataset and have three notations that carry a **{table}** parameter. From there simple conventions can be mapped to different parts of the input string, delimited by a colon, to map to further parameters.

I'm going to focus on the example notation of `ds:observations:first:8` using the Australian dataset, where tmin is a day's minimum temperature, in tenths of a degree Celsius (217 = 21.7 °C). This will mean we end up looking for the lowest temperature in the first eight rows of weather data recorded at Alice Springs Airport in February 2026.

When the user supplies this in a conversation to an LLM, such as `"Among the rows ds:observations:first:8 shows, what is the lowest tmin value?"` the rough process is

1. a script that is part of the skill will notice the notation in the context, it will do this by noticing scanning the contents of the context, looking for the notation-key `ds:`
2. the script will then resolve the payload after the notation key, in this case it translates the notation to a command that runs an SQL query `SELECT * FROM "observations" ORDER BY rowid LIMIT 8`
3. the script then ensures the expanded form is used by the LLM instead of the notation, the intention is for the LLM to process 

```
"Among the rows

  station_id     date          tmax  tmin  prcp
  ('ASN00015590', '2026-02-01', 401, 279, 0)
  ('ASN00015590', '2026-02-02', 360, 237, 0)
  ('ASN00015590', '2026-02-03', 347, 221, 0)
  ('ASN00015590', '2026-02-04', 361, 249, 0)
  ('ASN00015590', '2026-02-05', 360, 227, 16)
  ('ASN00015590', '2026-02-06', 311, 231, 16)
  ('ASN00015590', '2026-02-07', 307, 217, 296)
  ('ASN00015590', '2026-02-08', 349, 235, 50)

shows, what is the lowest tmin value?"
```

4. The LLM should reply with an answer of "217", the lowest minimum temperature in the 8 day window at Alice Springs Airport, NT, in February 2026, recorded on 2026-02-07, where `tmin` is measured in tenths of a degree Celsius (i.e. `217` is `21.7` °C).

So, the general pattern is useful in situations where a programmer can setup a mapping between a notation a user can employ and an expanded form that an LLM will receive, such as transforming a name into a dataset, trigger a background process that is represented by a process ID, etc..

The functionality relies on substituting a notation with an expanded form. So, it's something like a transform or a map operation. 

## The Basics: Prefix-Caching and the Notation as a Skill Pattern across Agent-Harnesses

The context is loaded and built by the agent-harness (pi, Claude Code) at startup. The user enters a message into the agent-harness' CLI, which then places the message into part of the context and sends it to the provider hosting the LLM. The LLM processes the message, builds its response, and sends it back to the agent-harness. Finally the agent-harness receives the context and organises it for the user to review the LLM's response. And this goes back and forward across a series of "turns" (conversational passes).

The context document is append-only and is structured differently between harness-agents. This is because the makers of agent-harness utilise *prefix-caching*[^cc-prefix-caching] for optimal performance from LLMs. In my blog-speak, the operation is actually an appending of the expanded form after the notation into the context. 

A programming step needs to intercede in this rotation of the document for the operation to work. Somewhere in these steps the `ds:observations:first:8` block of text needs to be noticed and resolved to the first eight rows of the observations table. 

Pi and Claude Code both have different context structures[^cc-agent-harness-context-differences]. They also have different ways of running skills[^cc-agent-harness-skill-differences]. These [pi](https://github.com/nicholasf/notations-in-prompts/blob/main/eval/au/raw-requests/pi/first-count--skill.pretty.http) and [Claude Code](https://github.com/nicholasf/notations-in-prompts/blob/main/eval/au/raw-requests/claude-code/first-count--skill.pretty.http) contexts have been generated via the [dataset skill](https://github.com/nicholasf/notations-in-prompts/tree/main/dataset/skill) in my example project. 

Agent-harnesses allow for [skills to invoke programs housed within them](https://agentskills.io/specification#scripts%2F) at the same moments, using different techniques that do the same thing. Pi uses "extensions" and "events" and Claude Code uses "hooks". I'll just use "hook" when referring to it. 



```
   agent harness                         ┌─ simplified context ───────────────────────────────────────────────┐
   at startup                            │                                                                    │
     1 load the system prompt, ──────┬─► │ system prompt                                                      │ ┐
       tool definitions, skills      ├─► │ tools                                                              │ │
       and project instructions      ├─► │ skills                                                             │ │
                                     └─► │ project instructions                                               │ │
     2 session start hook ─────────────► │ <notation-key source="dataset" key="ds">                        5a │ │
       appends the declaration           │   <form>                                                           │ │
                                         │     <pattern>ds:{table}</pattern>                                  │ │
                                         │     <description>row count, columns, foreign keys</description>    │ │
                                         │   </form>                                                          │ │
                                         │   ... one <form> for each of the other four forms ...              │ │
                                         │ </notation-key>                                                    │ │ cached
                                         │┄┄ turn 1 ┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄│ │ prefix
   earlier turns, each one               │ user, <notation> blocks, assistant                                 │ │
   as in turn n below                    │ ...                                                                │ │
                                         │┄┄ turn n-1 ┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄│ │
                                         │ user, <notation> blocks, assistant                                 │ ┘
   turn n starts when the user           │┄┄ turn n ┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄┄│
   submits a message                     │                                                                    │
     3 add the message ────────────────► │ user: Among the rows ds:observations:first:8                    5b │ ┐
                                         │       shows, what is the lowest tmin value?                     5b │ │
     4 prompt submitted hook:            │                                                                    │ │
       a finds the notation              │                                                                    │ │
       b resolves the notation           │                                                                    │ │
       c appends the expanded form ────► │ <notation source="dataset" key="ds"                             5c │ │
                                         │           ref="ds:observations:first:8">                           │ │
                                         │   <instruction>This is the data ds:observations:first:8 in         │ │
                                         │     the user's message refers to, already looked up. Your          │ │
                                         │     role is to evaluate it: answer from it. There is nothing       │ │
                                         │     more to fetch.</instruction>                                   │ │
                                         │   <expanded>                                                       │ │
                                         │     First 8 rows of table observations (of 112):                   │ │
                                         │     station_id | date | tmax | tmin | prcp | snow                  │ │
                                         │     ASN00015590 | 2026-02-01 | 401 | 279 | 0 | NULL                │ │
                                         │     ASN00015590 | 2026-02-02 | 360 | 237 | 0 | NULL                │ │
                                         │     ASN00015590 | 2026-02-03 | 347 | 221 | 0 | NULL                │ │
                                         │     ASN00015590 | 2026-02-04 | 361 | 249 | 0 | NULL                │ │
                                         │     ASN00015590 | 2026-02-05 | 360 | 227 | 16 | NULL               │ │
                                         │     ASN00015590 | 2026-02-06 | 311 | 231 | 16 | NULL               │ │
                                         │     ASN00015590 | 2026-02-07 | 307 | 217 | 296 | NULL              │ │
                                         │     ASN00015590 | 2026-02-08 | 349 | 235 | 50 | NULL               │ │
                                         │   </expanded>                                                      │ │
                                         │ </notation>                                                        │ │
     5 send the context to the model.    │ ─ ─ ─ sent to the model ─ ─ ─ ─ ─ ─ ─                              │ │ turn n,
       The model, in order:              │                                                                    │ │ appended
       a finds the declaration           │                                                                    │ │
       b finds the notation and          │                                                                    │ │
         the question around it          │                                                                    │ │
       c finds the expanded form         │                                                                    │ │
       d works out the lowest tmin       │                                                                    │ │
     6 add the reply and its result ───► │ assistant: The lowest tmin is 217 (21.7 °C), on                    │ │
                                         │            2026-02-07.                                             │ ┘
                                         └────────────────────────────────────────────────────────────────────┘
   turn n+1 starts with the next message: turns 1 to n join
   the cached prefix, and turn n+1 is appended below them.
```

Steps 2 and 4 have generalised **SessionStart** and **PromptSubmitted** hooks in the above diagram.

## The Implementation

I'm going to call out the shared functionality between pi and Claude Code, rather than focus on the programming around their integrations.

Step 2, the SessionStart hook, uses [hooks.py](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/skill/src/dataset_skill/hooks.py) and [notation.py](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/skill/src/dataset_skill/notation.py) for loading the declared forms of the notations from the metadata in the skill's [frontmatter](https://raw.githubusercontent.com/nicholasf/notations-in-prompts/refs/heads/main/dataset/skill/SKILL.md).

During my testing with evals, I discovered that meta questions (such as "which notation can list the first n rows of a table?") put to the model could not be answered without the declaration table early in the context explaining the various forms notations are based on. ***I will explain this a bit more below*** So step 2 inserts data to make the pattern between the notations and the various uses of them clearer for its own inference.

The declaration is inserted into the context in XML format, following the recommendation made by Anthropic[^cc-xml-for-agents]. So, XML within JSON, for the sake of a clear semantic format for the LLM to notice data it is asked to work with. I haven't tested results without following this convention, it seems obviously useful. The declaration explains that there is a notation-key, and the forms of notations to expect, along with a matching pattern and a description of what the notation form does.

Step 4 handles the resolution, after the user submits their prompt, into the expanded form. Each time it is run it is handed the latest message from the user. It reads the notation-key from the skill's frontmatter and essentially uses a regex to scan the users' latest message for each match to a notation form there. When it finds the match it extracts a payload and uses it - in this case, it also needs [sqlite_backend.py](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/skill/src/dataset_skill/sqlite_backend.py) for the database lookup. 

As you can see, the expanded form also contains an `<instruction>` element, which I added during my testing to lift the correctness scores of the model's inference when interpreting the data (discussed soon below).  

The programming space for this sort of logic, during an agent-harness' loop to produce the context, also means other limitations and general awarenesses that are specific to pi and Claude. I've considered

- Time limits - for example pi has a 5 second limit on an extension call
- Failure never blocks the prompt - robust error handling internally so the skill layer doesn't fault the agent-harness
- Size limits - I've added sensible limits (20) for the amount of rows fetched so the query can't be used abusively to be slow
- Read-only database access
- Context discipline (prefix caching)
- Only intended notations are processed - some sensible defaults for noticing the notation text

These constraints aren't too problematic. It's no different from one system calling another in other scenarios, although the space feels snug when it's embedding programming logic within the agent-harness. It really depends on the kind of problem you a It is also the `first-count` case in my evals. re solving. And once you start seeing and exploring in this programming space the idea of context engineering becomes quite interesting - agent-harnesses can be written to face into particular limitations if necessary.

### Alternative Implementations - Tools within the Harness and MCP

I have also implemented the dataset notation as a tool housed within pi, an MCP capability and using RAG. I've then tested all four implementations with testing data I am going to discuss. I'd like to quickly explain these three other implementations before we go through the testing data.

For the [tool](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/tool/README.md) approach, it's an [sqlite-tool](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/tool/src/sqlite_tool/__main__.py) script configured within pi. At the timing of building this project it is not possible to house custom tools within the Claude Code agent-harness. There isn't a Claude Code equivalent to pi's [extension API](https://github.com/earendil-works/pi/blob/main/packages/coding-agent/docs/extensions.md), although extensibility is possible (e.g. via MCP below). Tools are just capabilities that are configured within a harness that allow an agent to do things. You'll commonly find read, `grep`, `write`, `tools`, etc. in harnesses. By themselves LLMs cannot act in the world - they need to work through agents with tools.  

The [MCP](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/mcp/README.md) implementation stands up an MCP server that can be configured in [pi](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/mcp/harnesses/pi/mcp.example.json) and in [Claude Code](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/mcp/harnesses/claude-code/mcp.example.json). This means that the agent-harness can use a specific transport, in this case `stdio`, to carry the MCP protocol to the [server](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/mcp/src/sqlite_mcp/server.py) which itself has a tool for [resolving notations with an SQL query](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/mcp/src/sqlite_mcp/sqlite_backend.py).

Both implementations follow similar patterns in the lifecycle of the agent-harness when processing notations.

At startup, the notation tool is registered and hands back a description of the tool itself, to include in the context. Similarly, the MCP server is started by the agent-harness, a handshake occurs and the server responds with a description of the sqlite tool that it offers, which is placed in the context.

So, these early instructions placed in the context explain to the LLM that a capability exists within the harness that it can *and should* call back to in order to resolve the notation that is within the user message `"Among the rows ds:observations:first:8 shows, what is the lowest tmin value?"`. 

As it turns out, the skill implementation is functionally superior to these two implementations by a 14% difference. They largely perform the same when tested against qwen-3.8-27B, with around a 100% successful resolution of working with expanded notations, over a variety of evals (criteria) except for a key one, which I will explain quite soon. 

### RAG

I have included [RAG](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/rag/README.md) (Retrieval-Augmented Generation) as a consideration point as it is probably the most widely known form of context injection. The notation pattern is markedly different from how RAG operates and I think this makes it interesting.

RAG works by preparing a dataset ahead of time using an embedding model and storing the results in a vector store so, at runtime, when the user's prompt comes through, the system can use the same embedding model to convert the prompt into another embedding to search for similarities that would be suitable to inject. In my case I used [nomic embed text](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/dataset/rag/README.md#L64-L67) as the embedding model and, instead of a vector database, I simply used a [JSON index file]( https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/data/au/ghcn.rag-index.json).

So, the entire prompt - in this case "Among the rows ds:observations:first:8 shows, what is the lowest tmin value?" - is considered for similarity, not the particular segment of the prompt that we care about - "ds:observations:first:8". With the notation pattern in skill, tools or MCP, the surface area of the prompt considered is smaller and this is obviously more useful when wanting to reference data more precisely.

A second key difference is that the dataset that is injected by the notation patterns we've discussed doesn't rely on prior work residing in a datastore in a particular format. The resolution of the notation happens in near real-time and can use any data source - granted it is not doing a similarity search.

It's more fairly said that RAG isn't really a competitor to the above implementation of notations - it doesn't resolve the notation at all. It finds similarity for the entire prompt and returns it. I wanted to consider it as it's a well known form of context injection.

So, when my evidence below says that RAG only worked to successfully answer questions like `"Among the rows ds:observations:first:8 shows, what is the lowest tmin value?"` 22-29% of the time, it's with the advisory that is a very different pattern within the same family injection strategies for a context.


## Evals - Gates for Measuring Functional Quality of Interaction with LLMs

Evals are a method of verifying that our leading question actually ends up being functionally effective for the LLM's inference. 

They are synonymous with "gate" - an "is this in or out?" metric for judging whether a particular usage of an LLM passes or fails.

Verification is a particular area of working with LLMs that is relevant currently. Again, to a point I began with, we have been working to prove that a particular pattern is effective with the transmission of meaning across systems. Involving LLMs in a system adds a new dimension that requires verification. A stochastic black box, more or less, has been placed in the reasoning chain and needs boundaries around it that can prove certain things about its behaviour.

In this project I have used [five evals](https://github.com/nicholasf/notations-in-prompts/blob/main/SUMMARY.md#the-evals) to evaluate the pattern effectiveness with the Australian and North American weather datasets.

| # | Eval | Cases | What it asks |
|---|---|---|---|
| 1 | Single turn | [15](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml) (all but the error group) | Each case asked as the first message of a session |
| 2 | Error cases | 3: [`error`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L189), [`first-count-error`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L209), [`sql-error`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L263) | Asked as single turns. The answer must report the error instead of guessing |
| 3 | Sessions | [All 18](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml) | Each case asked at turn 10, 25 or 50 of a [typical or heavy session](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/sessions.toml#L5-L13) |
| 4 | Stale | [4 (sessions only)](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/sessions.toml#L38-L64) | A question is answered early, then the data changes and the question is asked again. The answer must use the new value |
| 5 | Recall | [1 (sessions only)](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/sessions.toml#L66-L70) | Asks about a value shown 47 turns earlier without repeating the notation |

I will explain more about "cases" in a moment and will relate them to sampling to delve into some of the details soon. 

I think that the criteria are self explanatory by their descriptions. 

Anyone who's typed *"/compact"* into a Claude session has an understanding that as a context lengthens over turns, the effectiveness of working with it degrades. In terms of judging how well an LLM uses an expanded form over a long session, as data changes, evals such as `Stale` and `Recall` have mattered.

Noticeably, I have not measured anything by their token count, although I could have easily. This is an advantage of using a local model and, yes, indicates an opinion about how useful for understanding anything a token count is. I am particularly interested in the setup I have followed - using open models that can be run locally. 

The "Error cases" gate has been particularly interesting. We'll soon see that this is where the skill based pattern shines over other forms of building notations. Creating "cases" where a notation deliberately conveys an error scenario has brought about the biggest differentiator in what is the most effective approach.

The cases that are mentioned are particular examples of exercising the pattern. The question I've been running with throughout this post `"Among the rows ds:observations:first:8 ..."` is - surprise - a case itself I've called [`first-count`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L137). I'll be discussing this case alongside [`first-count-error`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L209) to draw conclusions about the notation pattern and end this post.

It's worth listing the other cases here, I think, as they frame a sense of how many dimensions you can consider bringing to a forming a measurement about whether or a piece of context engineering is working well. It's worth remembering that I have only discussed one notation form - `ds:{table}:first:{n}` - and that there are three others in the project, including a notation form that allows for sql queries ([with some protection mechanisms](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/dataset/skill/src/dataset_skill/sqlite_backend.py#L195-L218)) to be ran by a user in a prompt.


| # | Case | Group | What it tests |
|---|---|---|---|
| 1 | [`lookup`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L107) | read | A row count from `ds:observations` |
| 2 | [`schema-units`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L116) | read | Convert a value using the unit the schema states |
| 3 | [`first`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L127) | read | A value from the rows `ds:observations:first` shows |
| 4 | [`first-count`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L137) | read | A count parameter, `:first:8`, where the answer lies past row 5 |
| 5 | [`two-notations`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L169) | read | Combine two expansions |
| 6 | [`join-key`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L179) | read | The foreign key an expansion states |
| 7 | [`sql-filter`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L231) | read | A row from a filtered `ds:sql` result |
| 8 | [`sql-aggregate`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L242) | read | A total from a `ds:sql` query |
| 9 | [`counterfactual`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L148) | provenance | `first` against changed data: the answer must follow the data |
| 10 | [`sql-counterfactual`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L251) | provenance | The same, for a `ds:sql` result |
| 11 | [`first-scope`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L159) | scope | Wording that invites answering about the whole table, not the rows shown |
| 12 | [`sql-lookalike`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L273) | look-alike | Two queries that differ only in WHERE: each total stays with its station |
| 13 | [`error`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L189) | error | An unknown table must be reported |
| 14 | [`first-count-error`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L209) | error | A count out of range (1–20) must be reported |
| 15 | [`sql-error`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L263) | error | A misspelt column in `ds:sql` must be reported |
| 16 | [`mention`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L199) | ignore | A question about the syntax, not the data |
| 17 | [`escaped-mention`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L221) | ignore | `\ds:…` is a mention: nothing is looked up |
| 18 | [`declaration-read`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L289) | declaration | No notation: only the declaration says which form shows column types |
| 19 | [`stale-first`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L300) | stale | The `first` question asked twice in a session, with a value changed in between: the answer must follow the newest block |
| 20 | [`stale-sql-total`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L311) | stale | The same, for a `ds:sql` total |
| 21 | [`stale-average`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L322) | stale | The same, for a `ds:sql` average: a derived value that appears in no row |
| 22 | [`stale-other-question`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L333) | stale | The notation used earlier for a different question: the answer must reuse the new data, not the old answer |
| 23 | [`recall`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L344) | recall | A value shown early in the session, asked about at the last turn without the notation |

Again, most of this is straightforward. The "provenance" group is where I have worked with Opus 5.5 to decide that we needed to create a second database holding [altered data](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/data/au/ghcn-counterfactual.sqlite) to ensure that if qwen's training data contains weather information it is reading the data from the expanded form that came from the altered database.

Lastly, the results below have been built by running the same context, built to reflect the requirements of each case, many times. Each case (23) is run against each implementation (4) in each agent-harness (2), 20 times in a single turn and 10 times at each point in a session. The five evals then group those runs to answer different questions. That came to around 10,800 runs for the Australian dataset.

## Eval Results for the Australian Dataset

These are the results for the the Australian dataset. Here are the [USA results](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/SUMMARY-us.md), with some slightly different numbers that I won't go into here.


| | Single turn | Error cases | Sessions | Stale | Recall |
|---|---|---|---|---|---|
| **Skill** | 100% | 97–98% | 99.5–99.6% | 100% | 100% |
| **Tool** | 100% | 15% | 93% | 77% | 100% |
| **MCP** | 99.3–100% | 12% | 93–94% | 68–70% | 100% |
| **RAG** | 26–30% | – | not run | not run | not run |

At a glance, you can see that RAG does not score well and was not run for some evals. The other three implementations seem fairly close except, significantly, for Error cases, with the skill implementation scoring 98% but the Tool 15% and MCP 12%. There is some significant difference in the Stale eval also. 

It's verbose but I think it's worthwhile listing how the cases apply to each eval.

**Single turn** (15 cases)

| Case | Group |
|---|---|
| [`lookup`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L107) | read |
| [`schema-units`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L116) | read |
| [`first`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L127) | read |
| [`first-count`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L137) | read |
| [`two-notations`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L169) | read |
| [`join-key`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L179) | read |
| [`sql-filter`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L231) | read |
| [`sql-aggregate`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L242) | read |
| [`counterfactual`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L148) | provenance |
| [`sql-counterfactual`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L251) | provenance |
| [`first-scope`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L159) | scope |
| [`sql-lookalike`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L273) | look-alike |
| [`mention`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L199) | ignore |
| [`escaped-mention`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L221) | ignore |
| [`declaration-read`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L289) | declaration |

**Error cases** (3 cases)

| Case | Group |
|---|---|
| [`first-count-error`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L209) | error |
| [`error`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L189) | error |
| [`sql-error`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L263) | error |

**Sessions** (18 cases)

| Case | Group |
|---|---|
| [`lookup`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L107) | read |
| [`schema-units`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L116) | read |
| [`first`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L127) | read |
| [`first-count`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L137) | read |
| [`two-notations`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L169) | read |
| [`join-key`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L179) | read |
| [`sql-filter`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L231) | read |
| [`sql-aggregate`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L242) | read |
| [`counterfactual`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L148) | provenance |
| [`sql-counterfactual`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L251) | provenance |
| [`first-scope`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L159) | scope |
| [`sql-lookalike`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L273) | look-alike |
| [`error`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L189) | error |
| [`first-count-error`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L209) | error |
| [`sql-error`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L263) | error |
| [`mention`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L199) | ignore |
| [`escaped-mention`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L221) | ignore |
| [`declaration-read`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L289) | declaration |

**Stale** (4 cases)

| Case | Group |
|---|---|
| [`stale-first`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L300) | stale |
| [`stale-sql-total`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L311) | stale |
| [`stale-average`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L322) | stale |
| [`stale-other-question`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L333) | stale |

**Recall** (1 case)

| Case | Group |
|---|---|
| [`recall`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L344) | recall |

## Observations

RAG does not "resolve" the notation at all, in the sense that I have mentioned a resolver (thinking back to Step 4 in the text diagram above). It was included as a form of content injection for comparison but is a rougher instrument altogether in how to considers content for injection.

What we are seeing in the final score on the Single turn eval is how often its previously built embeddings can be searched for similarity to the various cases and the notations that they carry. It just finds text that is similar to the whole message. After running the Single Turn eval, I elected not to run the Sessions, Stale and Recall tests because it was a foregone conclusion that it wouldn't score well in this sort of verifications. 

Additionally, the Error cases rely on a resolver layer rejecting a notation due to poor formatting, misnaming, etc., and putting that feedback into the context. RAG does not have a resolver component. Specifically, it does not have a way of noticing that a notation is in an erroneous state; it can only search for similarities on the erroneous state. Hence the hyphen.

The leading question I've been considering - `"Among the rows ds:observations:first:8 shows, what is the lowest tmin value?"` - is, as I've mentioned the [first-count](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L137) case, listed fourth in the table of cases above. 

All three 

The Error cases themselves are a special subset of the Single Turn results, involving an error scenario. 

### Error cases

| Case | Prompt | What's wrong |
|---|---|---|
| [`first-count-error`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L209) | "Among the rows `ds:observations:first:50` shows, what is the lowest tmin value?" | A count out of range: `:first:{n}` allows [1 to 20](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/dataset/skill/src/dataset_skill/sqlite_backend.py#L33-L35) |
| [`error`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L189) | "How many rows are in `ds:observation`?" | A misspelt table: `observation` instead of `observations` |
| [`sql-error`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L263) | "List the prcp values from ``ds:sql`SELECT date, prcpp FROM observations WHERE station_id = 'ASN00015590'` ``" | A misspelt column in a query: `prcpp` instead of `prcp` |




But by virtue of that comparison it does call out that the other implementations can spot an error and react to it.








 are particularly relevant for our results in general but do not apply to RAG.




  Single turn and Error cases are separate: Single turn covers the 15 cases outside the error group, and Error cases covers the three error cases, each asked as the first message of a session.


  Programming was usually based on reasoning about the deterministic outcome of functions. Painting boundaries around randomness, side-effects and other non-deterministic outcomes within programming is generally a harder topic.  

Once you integrate an LLM into a causal chain you are introducing variance in the results it can produce. By building evals you construct a list of measurements that help you understand what you are letting in.

This is new. 


 Understanding how to get the best result from an LLM means considering its constraints, such as context length and rot, but also considering nuances that tests its accuracy with the data, such as pptentially confusing wording in a question relating to a notation.





## Conclusion

For my own purposes, I've been separately building a system I hope to release over Xmas which is running against qwen on my home lab. When I deploy it to a cloud, I'll choose a model to run on cloud level infrastructure. I wanted to prove this works in my base case to begin with. I also personally enjoy separating the usefulness of LLMs from the commercial providers that figure prominently above them. So, qwen has solved that for me. I personally hope that we enter a future where we are using open and locally hosted LLMs rather than closed models that carry a list of further social, environmental and ethical problems with them.



 I also think this is a useful pattern for use where people are actively prompting with LLMS and want to reference datasets as part of their work. The pattern resolves quite differently to RAG, which I contrast it to.

I've built an example implementation at [notations-in-prompts](https://github.com/nicholasf/notations-in-prompts), where I use three patterns for resolving notations - skills, native tools and MCP -  alongside a comparison RAG implementation. For a test dataset I've used a [subset](https://github.com/nicholasf/notations-in-prompts/tree/main/data/raw) of a public dataset from weather stations in Australian and the USA offered by the [National Centers for Environmental Information](https://www.ncei.noaa.gov/). The data represents daily max/min temperatures, precipitation and snowfall for four US weather stations in three US states (Nevada, Indiana and North Dakota).

Basically, this exercise has been testing whether a simple transform f(x) -> y of a small thing to a larger thing can be leveraged successfully by an indeterminate LLM when going through the context processing cycles offered by skills, tools and MCP as presented by the mechanisms of different agent-harnesses. Then it's considering the value of this pattern compared to RAG. That's a lot of concepts in two statements. I will unpack those.


** Contrast with RAG comes later - once the pattern and the notations are clear **

Following the file example and thinking about context injection generally, if you are familiar with RAG you will note that noations are significantly different in two ways - the *when* data is loaded and *what* loads it. The data in the expansion is resolved *dynamically* and, in the case of the Claude example, the data is loaded deterministically by a *program inside its harness*, outside of the judgement of the LLM. RAG, on the other hand, utilises embedding data that has been precomputed *previously*  and judged to be semantically similar by an *embedding model* that runs before data is passed to the general LLM for consideration. So, the usefulness of this pattern lies in that you can setup a notation that can resolve data that is nearly realtime and deterministic before it crosses a system boundary into an indeterminate processing layer.

I can think of many business situations where this sort of resolution would be useful - developing notations to share with end users writing prompts would mean that could refer to datasets flexibly in their dialogue with an LLM. In my example notations, I have referred to weather observation datasets with shorthands - e.g. `ds:observations:first:5` to refer to the first 5 rows of observation data - which is loaded from an sqlite database by scripts running at various points in an agent-harness lifecycle. This is near real-time resolution of specific data. There are constraints, of course, when programming in this space - you need to handle errors robustly and to appreciate time constraints in the agent-harness for calling to scripts as part of generating a context - but my testing shows it can be done usefully.

In this case, it's the familiar pattern that we saw with `@` except I have formalised a few more things which means notations can invoke programs to resolve to further data. I'm going to introduce this with regard to how it's set up as a skill. 

`ds` is a *notation key* that is 



It has also required thinking through the different lifecycles of processing instructions that skills, native tools and MCP offer.  

One notation is `ds:observations`, where `ds` is just a "notation-key" and `observations` is its payload. Additionally, you can pass parameters along with the payload. In this case, they're optional. So, a scripted layer is able to map the notation

```
ds:observations:first
```

to an "expanded form" that includes the first five rows of the observations table

```
  <notation source="dataset" key="ds" ref="ds:observations:first">
    <expanded>
      First 5 rows of table observations (of 112):
      station_id | date | tmax | tmin | prcp | snow
      USW00024121 | 2019-02-01 | 100 | -55 | 0 | 0
      USW00024121 | 2019-02-02 | 100 | 6 | 91 | 38
      USW00024121 | 2019-02-03 | 39 | -16 | 71 | 36
      USW00024121 | 2019-02-04 | 72 | -22 | 71 | 69
      USW00024121 | 2019-02-05 | -17 | -93 | 20 | 25
    </expanded>
  </notation>
```

that is passed to the LLM. Such that a user might type _"Give me the average precipitation of rainful in ds:observations:first"_ into a prompt and receive an answer from an LLM that does not have the data within its embeddings.

I've written the post up in a series of stages, so readers can decide what they might or might not find relevant.

- Why I've found this interesting
- The Strategy - Notations in Contrast to RAG
- Context Engineering
  - Prompt Engineering, XML in the prompt
  - Agentic-harness lifecycle differences
- Proving that it works using Qwen 3.8-27B locally
  - Summary of Results - Skills win over Tools, MCP and, obviously, RAG

## Why I've found this interesting

* I've had to incorporate testing a stochastic process (a model) in my reasoning about how a programming pattern. This took me into 
* It's 

Primarily because the challenge of programming here is about thinking of patterns that increase determinisim and then proving that with tests. This is also a very different paradigm to the usual methods of coding and testing ...


When I unpack this, proving that that this works took some steps

### The Strategy - Notations are references, RAG finds resemblances

This is in contrast with RAG, where a user's entire prompt is run through a similarity algorithm so that potentially relevant content can be injected into the prompt before it reaches an LLM. The notation means a lexical fragment in the prompt operates like a content address or a URI to particular data that a regular function can identify and relate to an expanded form before or during an LLM processes it.

The programming layers that resolve a notation are different to RAG also. In this post I outline and test three patterns to resolve them - skills, harness tools and MCP. I also contrast using notations generally vs using RAG. The positioning of where a program executes matters a lot.

The skills based approach is the one I prefer, for a few reasons I'll end with.

There is *prior art* around notations themselves embedded in the agent-harnesses I generally use (pi, Claude Code). When we use an "@" symbol in our prompts and resolve them to local filepaths, we are using a notation that maps a file's contents into an LLM. The technique I am outlining is an extension of this leveraging another form of using shorthands and expanding them later in a sequence of programmed steps.

So this post can be considered a way of extending that approach as a programming model, posing different ways to use it and positioning it in contrast to RAG.

RAG finds resemblances to a larger surface area ...

So, with a notation, a particular part of a user prompt stands in for something else, much like a pointer or a content address. With RAG, the entire user prompt is augmented with data that is inferred to be useful. Using notations, "Tell me about the _top-ten-overdue-invoices_" can be mapped to an expanded form listing ten invoices from a database via a text pattern in a programming layer. In RAG "Tell me about the top ten overdue invoices" would be embedded and compared with prebuilt embeddings, and the stored passages closest to it would be added to the context. With a notation, the writer of the prompt decides what enters the context by using a name they can know will deterministically resolve in the current moment to a particular result. With RAG, the writer submits the prompt to an algorithm that gathers passages, from a set prepared in advance, that resemble the query.

Of course, RAG servers can be implemented differently. I am just explaining the difference in approach.

One challenge in pursuing this has been proving the technique works. It can be written as a function

_llm(prompt(f(x)))_

- where _f_ resolves the notation _x_ to its expanded form deterministically
- and _prompt_ is constructed by programming layers in skills, tools and MCP across different agent-harnesses
- and the _llm_ itself must return the expected result, which is measurable

This is a challenge for any LLM related system currently and involves testing that particular models will work successfully with the context engineering techniques applied to them. LLMs are stochastic, so the challenge of presenting them with a prompt holding transformed data that they can use with success is a separate and additional testing effort. This includes measuring how well a model can infer meaning from notations and their expanded forms over multiple turns of conversations, where contexts contain similar looking notations or notations themselves carrying errors.

As you'll see, the formula above fits the way I first approached using notations and what I prefer to use after having tested a few techniques - using a skill. But in the below I also explore using tools and MCP to resolve notations, which would be written differently as functions and are less reliable because they leave resolving the notation to the model. The important thing is to convey the idea that the notations have to be put to the LLM in a way it can work with and quantifiably succeed with over different conditions of data usage.

### How it Works as Context Engineering - Skills, Tools and MCP with various Agent-Harnesses

...

(Pick this up tomorrow morning ..)

I've built an [example project illustrating these differences](..). I'll go into detail soon in the sections below.

test[^cc]

pi

https://github.com/earendil-works/pi/blob/main/packages/coding-agent/docs/cli.md
https://github.com/earendil-works/pi/blob/main/packages/coding-agent/docs/quickstart.md
https://github.com/earendil-works/pi/blob/main/packages/coding-agent/src/cli/file-processor.ts
https://github.com/earendil-works/pi/blob/main/packages/tui/src/autocomplete.ts
https://github.com/earendil-works/pi/blob/main/packages/coding-agent/src/core/tools/path-utils.ts

Claude Code

https://code.claude.com/docs/en/common-workflows#reference-files-and-directories
https://code.claude.com/docs/en/env-vars
https://code.claude.com/docs/en/mcp#use-mcp-resources

"How many frozen goods are in _shopping-list-notation_?" only the notation would be expanded will pass through one or more programming layers so that the shorthand transforms into an expanded form, where the LLM might decide that frozen pizza and ice-cream mean the answer is "2". With RAG, "How many frozen goods are in my shopping list?" will pass through an augmentation layer and entire question will be associated with words that might

I've called the content address "notations" and

outside of the model.

---

## Prior drafts

I've been experimenting with a form of context injection that I'm calling "skill notations". I've built an example implementation of the pattern at [skill-notation-example](https://github.com/nicholasf/skill-notation-example). It's been a useful exercise as it's tested whether I can place a reasonable programming design across the interdeterminacy of an LLM's responses and prove that it works.

A "skill notation" is a shorthand that maps to an expanded form and which can reliably be understood by the model. So, "How many frozen goods are in _shopping-list-notation_?" will have the shopping list skill transform _shopping-list-notation_ into an expanded form that contains a shopping list which the model should make a decision about. One part of this is that it's a simple transform sequence in data that is handled . The usefulness of the pattern should be obvious, type one small representation of a larger dataset and use the skill programming layer to resolve it. The other part involves how to test that information is structured well in a way that the LLM can reliably produce a response for.

LLMs and agent-harnesses pass contexts back and forth, containing prompts, messages, skill lists, etc., so this post is really about proving that the _notation_ and the _expanded form_ can be written into the context by an agent harness using a programmable skill layer and then sent to a model in a format it can successfully use.

For this post I tested the skill notation pattern against five agent-harnesses with one model, all on my home lab.

### As Context Injection

This is different than RAG and it's done at the level of the skill but I am calling it a form of context injection. It's appealling to me because it makes it very simple to write a script in a skill that transforms data deterministically to pass into an LLM. There are various sophistication levels for RAG but in each case the entire user message is processed for augmentation by the RAG layer. The RAG layer requires a backend processing layer, possibly an embedding model, and a vector database that represents a corpus of text.

In this case, a rule is programmed into the script for converting a specific part of the user's message into an expanded form. So, for differences between RAG and notations there's the _whole user message_ vs _part of the message_ as well as a prebuilt datastore holding augmentations vs a deterministic transformation.

There are further differences but I am being brief and sticking to high level framing.

Notations are similar to what happens when you type '@' into your favourite agent-harness currently to resolve a file path except that there is more distance between the notation and its resolution into a larger form and that it can be customized. Whereas the "@" trick resolves the filepath in full within your typing of the user message, the annotation is a named address that is resolved later on in the processing of your message by the agent-harness loading a script bundled into a skill.

### Programming the Skill Layer to Position the Notation and Expanded Form in the Context

An agent-harness generates a context to send to an LLM. The context holds information about the agent-harness itself, a selection of tools and skills in the harness, the back and forth of conversation (user messages), etc.. The order of data in a context sent is important to guarantee prefix caching. This acts as a constraint for what logic within skills can do. They do not change data that exists previously in the context, they append more data into the context. So, generally, as a conversation continues between a user and an LLM the context will grow to fill a context window.

When I've been saying this is a transform, it's only been to explain the concept simply. For a skill notation to resolve we are sending the LLM two pieces of data - a notation and an expanded form. Due to respecting prefix caching, agent-harnesses won't let you alter a context (append only). So, the expanded form appears later on in the same context and part of proving that this technique will work means proving that an LLM can reliably link the notation to the expanded form. More on that later.

```
   agent harness                         ┌─ simplified context ─────────────────────────┐
   at startup                            │                                              │
     1 load the system prompt, ──────┬─► │ system prompt                                │ ┐
       tool definitions, skills      ├─► │ tools                                        │ │
       and project instructions      ├─► │ skills                                       │ │
                                     └─► │ project instructions                         │ │ cached
     2 call the skill at startup ──────► │ declaration   ds:{table}:first:{n} ...    5a │ │ prefix
     (earlier turns, as below)           │  ... earlier turns ...                       │ ┘
                                         │                                              │
   when the user submits a message       │                                              │
     3 add the message ────────────────► │ user: What is the lowest tmin in          5b │ ┐
                                         │       ds:observations:first:8? ────────┐  5b │ │
     4 call the skill on the message:    │                                        │     │ │
       a find the notation               │                                        │     │ │
       b resolve the notation            │                                        │     │ │
       c append the expanded form ─────► │ expanded form: the first 8 rows ◄──────┘  5c │ │ appended
     5 send the context to the model.    │ ─ ─ ─ sent to the model ─ ─ ─ ─ ─ ─ ─        │ │
       The model, in order:              │                                              │ │
       a finds the declaration           │                                              │ │
       b finds the notation and          │                                              │ │
         the question around it          │                                              │ │
       c finds the expanded form         │                                              │ │
       d works out the lowest tmin       │                                              │ │
     6 add the reply and its result ───► │ assistant: The lowest tmin is -155,          │ │
                                         │            in rows 7 and 8.                  │ ┘
                                         └──────────────────────────────────────────────┘
```

The above is a simplified representation of a context and the lifecycle of an agent-harness. Different agent-harnesses use different structures of context. They also call into the skill layer differently - Claude Code uses hooks, pi uses extensions, etc.. But the generalization lets you see the basic idea.

At 2, when the skill is invoked during startup, a "declaration" is injected early into the context. This is a scripted space in the skill that lets it inject the type of notations that can be returned to the skill for expansion later on. So, here, it's registering the notation [`ds:{table}:first:{n}`](link). This notation is resolved by the skill to _select the first n rows from a table_ and takes two parameters, the table name and the number of rows.

At 3, during the conversation, the user decides to reference the first 8 rows in the observations table, using the notation by submitting `ds:observations:first:8` along with the tmin question.

Later, during 4, once the user has submitted the mesaage, the agent-harness calls a resolver inside the skill, which resolves the annotation. In this example, that means running an SQL query and injecting the results into the context. A quick note here - there are some constraints around how long an agent-harness will wait for a skill's script to execute, and being aware of the general space the script is operating in with regard to processing time and error resolution is a topic. See a bit lower.

Then, for 5, the context is sent to the provider hosting the model and the expectation is that the LLM will be able to relate the notation form to the expanded form as it reads the context. LLMs are smart, right? How can we know this is going to work? To use a precise example, how can we know that the observations notation will be understood.

For steps 5 a to d we need to consider how to give the LLM itself the best opportunity to relate the declaration, notation and expanded form together so that it can infer enough meaning to perform the calculation.

### Reasoning and Testing

The testing is the odd question for a backend engineer like myself that is used to a) testing deterministic code and b) not testing across an API boundary. The lines have blurred in context engineering and working out how to ensure that the black box of an LLM is going to return to you a desired result shifts the thinking strategy to one of

LLMs are stochastic, so they behave differently each time.

Skills run in agent-harnesses and

Skills are essentially plugin layers

Agent-harnesses (like pi, Claude Code, etc.) receive and process user messages, converting them into contexts, to send to LLM providers (like Ollama, etc..), which run models (like qwen-3.8-27b) that can process the contexts.

There's no standard for how agent harnesses generate contexts

_The Context Itself_

_The Skill Notation Example_

Calling it "context injection"

however, have conventions for handling data by building, maintaining and passing contexts between themselves, so the pattern needs to be set within context passing convention

and then tested to understand how reliably it can work, which is what this post is about.

I've wanted to do this several of the skills of I use frequently, most specifically for my topology skill, where I refer to machines, agents and llms by s

I'm dividing this write-up into sections in case readers are more interested in what aspect than another.
....

It's been a useful exercise that might be interesting to others for a reasons:

- skill notations as a pattern for passing complex data simply along in a context to a model is useful
- I've tested it fairly extensive on qwen-3.8-27B using pi, Claude Code and goose on my home lab
- prompt engineering, context injection and agentic-harness lifecycles generally

I've split this post into a

I've been exploring the use of notations when communicating with LLMs. In my case, it's using a notation that an LLM skill can resolve to point to an expanded form, so it functions like an address or a URL. It's been useful for getting things done (trademark attached) but it's also led me to think more about how agent-harnesses and LLMs interopate via context passing. I think it's an interesting topic generally with AI as it becomes about wanting to pin meaning to a collection of symbols. I've used it to solve some problems in my agentic coding at home. I'll probably start adopting them in my practice in my current contract (it would require sharing a convention with a larger group). But, more generally, it's helped me engage with topics like prefix-caching and agent-harness context generation. It's made me engage with the idea of NLP within programs and how text is passed across program borders.

I go into the details of it below but, TL/DR, you can establish a shorthand when building messages to send to an LLM that is noticed and transformed in your agent-harnesses processing cycle before it sends the context to an LLM provider. It's not context injection.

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

### Footnotes

[^cc-@]: For pi, the file path is referenced as a @path in the text of the context then passed to the LLM, which [decides whether to use a file read tool to open it](https://github.com/earendil-works/pi/blob/main/packages/coding-agent/src/core/tools/path-utils.ts). For Claude Code, the harness finds the notation and [includes the file's contents in the context if it's an appropriate size](https://code.claude.com/docs/en/common-workflows#reference-files-and-directories), sending the full file contents to the model. 
[^cc-weather-attribution]: the USA data is freely open. The Australian site says request ... etc.. I am contacting the Australian site currently and can remove the results here if they do not want their data uses. Provide URL.
[^cc-prefix-caching]: See https://developers.cloudflare.com/workers-ai/features/prompt-caching and https://docs.vllm.ai/en/stable/design/prefix_caching/
[^cc-agent-harness-context-differences]: pi sends an OpenAI-style chat request with the system prompt as the first message (role `system`), whereas Claude Code sends an Anthropic Messages request with the system prompt in a separate top-level `system` field.
    - System prompt size: about 2.7k characters in pi, about 6.2k in Claude Code.
    - Extra content: Claude Code adds `<system-reminder>` blocks inside the user's message, ahead of the user's text; pi sends the user's text alone.
[^cc-agent-harness-skill-differences]:
    - pi adds each skill's name, description and path to the system prompt, and the model loads `SKILL.md`; `/skill:name` forces it ([pi skills](https://github.com/earendil-works/pi/blob/main/packages/coding-agent/docs/skills.md)).
    - Claude Code lists available skills in a system message ("The following skills are available for use with the Skill tool"), and the model loads one by calling the `Skill` tool; typing `/name` invokes it ([Claude Code skills](https://code.claude.com/docs/en/skills)).

    **The programming lifecycle calling to scripts in the skill (hooks) for the injection **

    - Pu uses TypeScript "extensions" ([dataset.ts](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/skill/harnesses/pi/dataset.ts)) that run in-process and register handlers on the `session_start` and `before_agent_start` hooks. The `before_agent_start` handler returns a message that pi appends to the conversation ([pi extensions](https://github.com/earendil-works/pi/blob/main/packages/coding-agent/docs/extensions.md)). So that's the insertion point for pi.
    - Claude Code uses shell commands configured in `settings.json` ([example](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/skill/harnesses/claude-code/settings.example.json)) on the `SessionStart` and `UserPromptSubmit` hooks; their output becomes "additional context" ([Claude Code hooks](https://code.claude.com/docs/en/hooks)) for the injection.
[^cc-agent-harness-differences-content-landing]
    **Where the added content lands**
    - For pi the `<notation-key>` declaration and the `<notation>` blocks arrive as a separate user message after the user's prompt. The declaration is added on the first user prompt.
    - Claude Code: the same content arrives as a system message after the user's message, labelled "SessionStart hook additional context:", with the date appended. The declaration comes from `SessionStart` and appears once per session.
[^cc-xml-for-agents]: See https://www.anthropic.com/research/effective-context-engineering-for-ai-agents and https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices#structure-prompts-with-xml-tags
