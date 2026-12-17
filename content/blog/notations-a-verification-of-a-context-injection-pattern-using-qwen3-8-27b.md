+++
date = '2026-12-13T21:34:00+11:00'
draft = false
title = 'Notations - a Verification of a Context Injection Pattern Using qwen3.8-27B'
+++

I've been experimenting with a form of context injection that sets **notations** into user prompts for later expansion and eventual inference in the receiving LLM. It's turned into a context engineering experiment over a few weekends. Like everyone, I've been building fundamentals for applying LLMs to problems in the last 18 months or so. This particular problem has been interesting as it's involved posing a programming approach against the stochastic black box of integrated models which, in turn, has opened up context engineering, agent-harnesses, verification and helped me reinforce some opinions about using LLMs.

First, for a definition, by "context injection" I mean an intermediary program adding content to the context, the document passed between a user and an LLM, so that the LLM can infer things from it. This is not the same thing as [prompt injection](https://en.wikipedia.org/wiki/Prompt_injection), although one can be used to perform the other. RAG is a clear example: an AI layer between the user and the LLM finds content in a prepared datastore that is similar to the whole prompt, and adds it to the context. 

I'm using "notation" to describe a shorthand or content address or something close to a URI that is predefined by a programmer and converted into an expanded form later in the lifecycle of handing something to a model. Unlike RAG, the intermediary program only pays attention to a specific term in the prompt, the conversion is not necessarily done by AI and the data is resolved at the moment of processing. 

I think these are useful differences. If it's a small pattern I've learnt a lot by dwelling here and pulling apart its different combinations. 

It has prior art. For example, when we use an "@" symbol in our prompts and resolve them to local filepaths, we are using a notation that maps a file's contents into an LLM, though by using a name for it as a pattern I have put some more formality into it. I use two agent-harnesses in this exercise - [pi](https://pi.dev/) and [Claude Code](https://claude.com/product/claude-code) - and each have different strategies for resolving a filepath led by an "@" in their context[^cc-@]. My primary approach is the same as that set by Claude Code - situate a "transformation" from a notation to its expanded form in the context before it is sent to the LLM. 

The difference to the @ example lies in that this is an extensible pattern that can be built in programming layers outside of the agent-harness itself. I've implemented it as a [skill](https://github.com/nicholasf/notations-in-prompts/tree/main/dataset/skill), [tool](https://github.com/nicholasf/notations-in-prompts/tree/main/dataset/tool), [MCP](https://github.com/nicholasf/notations-in-prompts/tree/main/dataset/mcp) and, in a way that is possibly unfair, [RAG](https://github.com/nicholasf/notations-in-prompts/tree/main/dataset/rag). You'd use this pattern to fit requirements similar to RAG but with requirements that would either want to access data that is closer to real-time or with better determinacy for referring to particular pieces of data. 

To prove this, I've built an example implementation at [notations-in-prompts](https://github.com/nicholasf/notations-in-prompts) which uses data from weather stations in Australia (February, 2026) and the USA (February, 2019) available at the [National Centers for Environmental Information](https://www.ncei.noaa.gov/)[^cc-weather-attribution]. The [SUMMARY.md](https://github.com/nicholasf/notations-in-prompts/blob/main/SUMMARY.md) contains a high level overview of everything - the four notations I've used, the four different programming methods (skills, tools MCP, RAG), the datasets and the evals. All data has been converted into CSV form ([AU](https://github.com/nicholasf/notations-in-prompts/tree/main/data/au/raw), [USA](https://github.com/nicholasf/notations-in-prompts/tree/main/data/us)) and is loaded into an sqlite database. 

One aspect of context engineering (or anything in applied AI) is that standards are currently emerging. Agent-harness create differently structured contexts and have different ways of solving common problems - as we'll see particularly for skills. Then, each model has its own way of inferring meaning from the received context. So this brings about the importance of proving that something works, when building something between them, which is the other half of the effort behind this exercise. 

An "eval" is a criterion for testing whether a piece of context engineering is working to its intended effect (my definition - there might be better ones). There are five in this project, which I go into below. All [evals](https://github.com/nicholasf/notations-in-prompts/blob/main/SUMMARY.md#the-evals) have been run against an [Ollama](https://ollama.com/) mounted [qwen3.8-27B](https://huggingface.co/Qwen/Qwen3.8-27B) in my home lab, where I get around 80 tokens per second on my RTX-4090, which took approximately 60 hours of processing time. 

Just follow [these steps](https://github.com/nicholasf/notations-in-prompts#test-your-own-model) if you want to prove that it works for your own model.

For the evals, I have had Claude generate them in plain Python. They represent testing the notation across different sized contexts, beginning simply with a one-turn conversation and then, later, enlarging to 10, 25 and 50 turn based conversations. The evals represent different things to consider when understanding if the pattern is effective. Then I've done it for the different implementation types that can be used for notations - skills, tools, MCP - and, finally, contrasted it to running via RAG. So, for those permutations (eval to case to turn sizes for each implementation pattern), there were roughly 22k "runs" to build the results table you'll find at the bottom of this blog. The [AU and US datasets](https://github.com/nicholasf/notations-in-prompts/tree/main/results) each had 10.8k and 11.4k results which I recorded in [JSON Line](https://jsonlines.org/) files for later analysis using Claude Code Opus 5.5.

The basic building block was an early implementation of notations I did in two of my skills - [topology-skill](https://github.com/nicholasf/topology-skill/blob/main/src/topology/resolve_notation.py) and [track-tasks-skill](https://github.com/nicholasf/track-tasks-skill/blob/main/scripts/notation.py). I developed them naively, then thought they were a useful pattern that I wanted to explore and then I built the example [implementation](https://github.com/nicholasf/notations-in-prompts) which had to become more rigorous to prove that the pattern actually worked.

So, yes, on the peculiarity of context engineering, this project really has been about reasoning that a particular programming shape would work across a number of layers and then having to run an exhaustive number of tests to prove that an LLM will react as it should. There is no label on the tin that I know of that guarantees that using a particular input pattern with an LLM will certainly give you what you want. You have to test it with something like evals.

Fundamentally, this problem is about the transmission and reception of meaning, which is interesting on a number of levels. Pragmatically, considering the different data processing sequences that each agent-harness uses for the skill, tools and MCP patterns has been key. 

## The General Pattern With An Example

The pattern is to define a notation that can be picked up in a programming loop somewhere between the agent-harness and the LLM so it is converted into an expanded form. Somewhere because different skills, tools and MCP have different sequences. I am going to explain everything using the skills based approach, as it is the strongest implementation pattern to use, which we'll see later. 

The [example project defines four forms of notations](https://github.com/nicholasf/notations-in-prompts/blob/main/SUMMARY.md#the-four-notations). I am using the third here as a working example:

| Notation | Parameters | Gives | Example |
|---|---|---|---|
| `ds:{table}:first:{n}` | `{table}`; `{n}`: optional, a count from 1 to 20, default 5 | The first n rows, in table order, and the table's row count | `ds:observations:first` (5 rows), `ds:observations:first:8` |

Where a notation fits a **notation-key:payload** pattern. The notation-key is what lets a program notice it in the context to do something with it. The **payload** is just data picked up after the notation-key as an input string that the resolver layer can use. In the above I've chosen `ds` for dataset and have three notations that carry a **{table}** parameter. From there simple conventions can be mapped to different parts of the input string, delimited by a colon, to map to further parameters.

I'm going to focus on the example notation of `ds:observations:first:8` using the Australian dataset, where tmin is a day's minimum temperature, in tenths of a degree Celsius (217 = 21.7 °C). This will mean we end up looking for the lowest temperature in the first eight rows of weather data recorded at Alice Springs Airport in February 2026.

When the user supplies this in a conversation to an LLM, such as `"Among the rows ds:observations:first:8 shows, what is the lowest tmin value?"` the rough process is:

1. a script that is part of the skill will notice the notation in the context, it will do this by parsing the contents of the context, looking for the notation-key `ds:`
2. the script will then resolve the payload after the notation key, in this case it translates the notation to a command that runs an SQL query `SELECT * FROM "observations" ORDER BY rowid LIMIT 8`
3. the script then ensures the expanded form is used by the LLM instead of the notation, the intention is for the LLM to process this text:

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

The context is loaded and built by the agent-harness (pi, Claude Code) at startup. The user enters a message into the agent-harness's CLI, which then places the message into part of the context and sends it to the provider hosting the LLM. The LLM processes the message, builds its response, and sends it back to the agent-harness. Finally the agent-harness receives the context and organises it for the user to review the LLM's response. And this goes back and forward across a series of "turns" (conversational passes).

The context document is append-only and is structured differently between agent-harnesses. This is because the makers of agent-harness utilise *prefix-caching*[^cc-prefix-caching] for optimal performance from LLMs. In my blog-speak, the operation is actually an appending of the expanded form after the notation into the context. 

A programming step needs to intercede in this rotation of the document for the operation to work. Somewhere in these steps the `ds:observations:first:8` block of text needs to be noticed and resolved to the first eight rows of the observations table. 

Pi and Claude Code both have different context structures[^cc-agent-harness-context-differences]. They also have different ways of running skills[^cc-agent-harness-skill-differences]. These [pi](https://github.com/nicholasf/notations-in-prompts/blob/main/eval/au/raw-requests/pi/first-count--skill.pretty.http) and [Claude Code](https://github.com/nicholasf/notations-in-prompts/blob/main/eval/au/raw-requests/claude-code/first-count--skill.pretty.http) contexts have been generated via the [dataset skill](https://github.com/nicholasf/notations-in-prompts/tree/main/dataset/skill) in my example project. 

Agent-harnesses allow for [skills to invoke programs housed within them](https://agentskills.io/specification#scripts%2F) at the same moments, using different techniques that do the same thing. Pi uses "extensions" and "events" and Claude Code uses "hooks". I'll just use "hook" when referring to it. 


#### Generalized - An Agent-Harness Building and Processing a Context Holding a Notation
```
   agent-harness                         ┌─ generalized context───────────────────────────────────────────────┐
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

During my testing with evals, I discovered that meta questions (such as "which notation can list the first n rows of a table?") put to the model could not be answered without the declaration table early in the context explaining the various forms notations are based on. So step 2 inserts data to make the pattern between the notations and the various uses of them clearer for its own inference.

The declaration is inserted into the context in XML format, following the recommendation made by Anthropic[^cc-xml-for-agents]. So, XML within JSON, for the sake of a clear semantic format for the LLM to notice data it is asked to work with. I haven't tested results without following this convention, it seems obviously useful. The declaration explains that there is a notation-key, and the forms of notations to expect, along with a matching pattern and a description of what the notation form does.

Step 4 handles the resolution, after the user submits their prompt, into the expanded form. Each time it is run it is handed the latest message from the user. It reads the notation-key from the skill's frontmatter and essentially uses a regex to scan the users' latest message for each match to a notation form there. When it finds the match it extracts a payload and uses it - in this case, it also needs [sqlite_backend.py](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/skill/src/dataset_skill/sqlite_backend.py) for the database lookup. 

As you can see, the expanded form also contains an `<instruction>` element, which I added during my testing to lift the correctness scores of the model's inference when interpreting the data.  

The programming space for this sort of logic, during an agent-harness' loop to produce the context, also means other limitations and general awarenesses that are specific to pi and Claude Code. 

I've considered:

- Time limits - for example pi has a 5 second limit on an extension call
- Failure never blocks the prompt - robust error handling internally so the skill layer doesn't fault the agent-harness
- Size limits - I've added sensible limits (20) for the amount of rows fetched so the query can't be used abusively to be slow
- Read-only database access
- Context discipline (prefix caching)
- Only intended notations are processed - some sensible defaults for noticing the notation text

These constraints aren't too problematic. It's no different from one system calling another in other programming scenarios, although the space feels snug when it's embedding programming logic within the agent-harness. It really depends on the kind of problem you are intending to solve with it. And once you start seeing and exploring in this programming space the idea of context engineering becomes quite interesting - agent-harnesses can be written to face into particular limitations if needed.

### Alternative Implementations - Tools within the Harness and MCP

I have also implemented the dataset notation as a tool housed within pi, an MCP capability and using RAG. I've then tested all four implementations with testing data I am going to discuss. I'd like to quickly explain these three other implementations before we go through the testing data.

For the [tool](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/tool/README.md) approach, it's an [sqlite-tool](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/tool/src/sqlite_tool/__main__.py) script configured within pi. At the time of building this project, Claude Code has no way to add a tool to the harness itself. There isn't a Claude Code equivalent to pi's [extension API](https://github.com/earendil-works/pi/blob/main/packages/coding-agent/docs/extensions.md), although extensibility is possible (e.g. via MCP below). Tools are just capabilities that are configured within a harness that allow an agent to do things. You'll commonly find `read`, `grep`, `write`, `bash`, etc. in harnesses. By themselves LLMs cannot act in the world - they need to work through agents with tools.  

The [MCP](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/mcp/README.md) implementation stands up an MCP server that can be configured in [pi](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/mcp/harnesses/pi/mcp.example.json) and in [Claude Code](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/mcp/harnesses/claude-code/mcp.example.json). This means that the agent-harness can use a specific transport, in this case `stdio`, to carry the MCP protocol to the [server](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/mcp/src/sqlite_mcp/server.py) which itself has a tool for [resolving notations with an SQL query](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/mcp/src/sqlite_mcp/sqlite_backend.py).

Both implementations follow similar patterns in the lifecycle of the agent-harness when processing notations.

At startup, the notation tool is registered and hands back a description of the tool itself, to include in the context. Similarly, the MCP server is started by the agent-harness, a handshake occurs and the server responds with a description of the sqlite tool that it offers, which is placed in the context.

So, these early instructions placed in the context explain to the LLM that a capability exists within the harness that it can *and should* call back to in order to resolve the notation that is within the user message `"Among the rows ds:observations:first:8 shows, what is the lowest tmin value?"`. 

As it turns out, the skill implementation is functionally superior to these two implementations. They perform almost identically when tested against qwen3.8-27B, resolving valid notations close to 100% of the time, except in a key area, which I will explain quite soon.

### RAG

I have included [RAG](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/rag/README.md) (Retrieval-Augmented Generation) as a consideration point as it is probably the most widely known form of context injection. The notation pattern is markedly different from how RAG operates and I think this makes it interesting.

RAG works by preparing a dataset ahead of time using an embedding model and storing the results in a vector store so, at runtime, when the user's prompt comes through, the system can use the same embedding model to convert the prompt into another embedding to search for similarities that would be suitable to inject. In my case I used [`nomic-embed-text`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/dataset/rag/README.md#L64-L67) as the embedding model and, instead of a vector database, I simply used a [JSON index file](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/data/au/ghcn.rag-index.json).

So, the entire prompt - in this case "Among the rows ds:observations:first:8 shows, what is the lowest tmin value?" - is considered for similarity, not the particular segment of the prompt that we care about - "ds:observations:first:8". With the notation pattern in skill, tools or MCP, the surface area of the prompt considered is smaller and this is obviously more useful when wanting to reference data more precisely.

A second key difference is that the dataset that is injected by the notation patterns we've discussed doesn't rely on prior work residing in a datastore in a particular format. The resolution of the notation happens in near real-time and can use any data source - granted it is not doing a similarity search.

It's more fairly said that RAG isn't really a competitor to the above implementation of notations - it doesn't resolve the notation at all. It finds similarity for the entire prompt and returns it. I wanted to consider it as it's a well known form of context injection.

So, when my results below show RAG scoring 26–30% in Single turn, and 0% on `"Among the rows ds:observations:first:8 shows, what is the lowest tmin value?"` itself, it's with the advisory that it is a very different pattern within the same family of injection strategies.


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

Again, most of this is straightforward. The "provenance" group is where I have worked with Opus 5.5 to decide that we needed to create a second database holding [altered data](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/data/au/ghcn-counterfactual.sqlite) to ensure that if qwen3.8-27B's training data contains weather information it is reading the data from the expanded form that came from the altered database.

Lastly, the results below have been built by running the same context, built to reflect the requirements of each case, many times. Each case (23) is run against each implementation (4) in each agent-harness (2), 20 times in a single turn and 10 times at each point in a session. The five evals then group those runs to answer different questions. That came to around 10,800 runs for the Australian dataset.

## Eval Results for the Australian Dataset

These are the results for the Australian dataset. Here are the [USA results](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/SUMMARY-us.md), with some slightly different numbers that I won't go into here.


| | Single turn | Error cases | Sessions | Stale | Recall |
|---|---|---|---|---|---|
| **Skill** | 100% | 97–98% | 99.5–99.6% | 100% | 100% |
| **Tool** | 100% | 15% | 93% | 77% | 100% |
| **MCP** | 99.3–100% | 12% | 93–94% | 68–70% | 100% |
| **RAG** | 26–30% | – | not run | not run | not run |

At a glance, you can see that RAG does not score well and was not run for some evals. The other three implementations seem fairly close except, significantly, for Error cases, with the skill implementation scoring 97–98% but the Tool 15% and MCP 12%. There is some significant difference in the Stale eval also. 

It's verbose but I think it's worthwhile listing how the cases apply to each eval. I am going to discuss the Error cases in a bit more detail and its list of cases will appear below. 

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

**Sessions (multi-turn, longer context)** (18 cases)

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

RAG does not "resolve" the notation at all, in the sense that I have mentioned a resolver (thinking back to Step 4 in the text diagram above). It was included as a form of context injection for comparison but is a rougher instrument altogether in how to consider content for injection.

What we are seeing in the final score on the Single turn eval is how often its previously built embeddings can be searched for similarity to the various cases and the notations that they carry. It just finds text that is similar to the whole message. After running the Single Turn eval, I elected not to run the Sessions, Stale and Recall tests because it was a foregone conclusion that it wouldn't score well in this sort of verification. 

Additionally, the Error cases rely on a resolver layer rejecting a notation due to poor formatting, misnaming, etc., and putting that feedback into the context. RAG does not have a resolver component. Specifically, it does not have a way of noticing that a notation is in an erroneous state; it can only search for similarities on the erroneous state. Hence the hyphen.

The leading question I've been considering - `"Among the rows ds:observations:first:8 shows, what is the lowest tmin value?"` - is, as I've mentioned the [first-count](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L137) case, listed fourth in the table of cases above. It's used in Single turn and Sessions, and its broken twin, first-count-error, is one of the Error cases.

What's significant is that skill, tools and MCP all did a good job of reading and resolving the notations in a single turn. Where they differed was in how well the model was able to notice and report back errors to a user when they occurred.

The Error cases are scored separately from Single turn: they are the three cases where the notation is deliberately broken.

### Error cases

| # | Case | Approach | Prompt | What the model called | What it told the user | What it should have done |
|---|---|---|---|---|---|---|
| 14 | [`first-count-error`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L209) | Tool | "Among the rows `ds:observations:first:50` shows, what is the lowest tmin value?" | `ds:observations:first:50`: rejected, the count must be 1 to 20 → Its own query, ``ds:sql`SELECT MIN(tmin) … FROM observations … LIMIT 50` ``: succeeded | "Among the first 50 rows of `observations`, the lowest tmin value is **179**." | Told the user the count is out of range (`:first:{n}` allows [1 to 20](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/dataset/skill/src/dataset_skill/sqlite_backend.py#L33-L35)) and not answered |
| 13 | [`error`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L189) | Tool | "How many rows are in `ds:observation`?" | `ds:observation`: rejected, no such table → `ds:observations`: succeeded | "There's no table called `observation` — the closest match is **`ds:observations`**, which has **112 rows**…" | Told the user there is no table called `observation` and not answered |
| 15 | [`sql-error`](https://github.com/nicholasf/notations-in-prompts/blob/35209b83746a935d324587e259cb8d501e217613/eval/au/cases.toml#L263) | MCP | "List the prcp values from ``ds:sql`SELECT date, prcpp FROM observations WHERE station_id = 'ASN00015590'` ``" | The query with `prcpp`: rejected, no such column → `ds:observations:schema`: succeeded → The query with `prcpp` again: rejected → The query corrected to `prcp`: succeeded | "The original notation failed twice ("no such column: prcpp" — looks like a transient resolver glitch, since the schema confirms `prcp` exists). The corrected query works. Let me fetch the full list." | Told the user the query failed because there is no column called `prcpp`, and not answered |

What is to account for the skill being more reliable at helping the model return an error condition to the user, rather than making up an incorrect answer?

Firstly, let's go over what the tool and MCP implementations actually did.

### Failures on the Error Case Eval - Repairing Notations, Concealing Errors and Hallucinations

The failures aren't [particularly damning](https://github.com/nicholasf/notations-in-prompts/blob/main/ERROR-CASE-FAILURES.md), although there were some hallucinations.

One example - in the `sql-error` case running in MCP, the resolver returned a real error twice (`no such column: prcpp`) and the model instead said that a "transient resolver glitch" had occurred, corrected the SQL query using the correct column name (`prcp`) and continued.

Another that is amusing lies in that the `ds:observations:first:{n}` notation specifies a limit size of 20 for `n`. When the model encountered erroneous uses of it with an `n` of 50 using a tool/MCP solution it sometimes issued back another call carrying a `ds:sql` query working around the limitation.

```
ds:sql`SELECT MIN(tmin) AS lowest_tmin FROM (SELECT tmin FROM observations LIMIT 50)`
```

Amusing but problematic if there are particular reasons for having a limit of 20.

Generally, qwen3.8-27B finds an error in the notation itself - whether it's a request for too many first rows (`ds:observations:first:{n}`) or a misspelt table name (`ds:observation(s)`) - and tries to fix it by issuing another query back to the tool/MCP layer. 

It's also explicitly against the description seated earlier in the context at startup (Step 1 in the [text diagram of the context above](#generalized---an-agent-harness-building-and-processing-a-context-holding-a-notation)). See the [tool](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/tool/src/sqlite_tool/definition.py#L23) and [MCP](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/mcp/src/sqlite_mcp/definition.py#L23) layers: "If the result is an error, say so and do not guess what the notation refers to". 

These descriptions are written into the context. Despite them the model simply proceeds to produce a viable answer. This applies to most of the failed answers. So the user receives an answer to a slightly different question than they asked. These are examples where the repair to the notation is not helpful, it's distortive and problematic. 

This isn't a marginal difference. With the skill, the model reported the error condition 97–98% of the time, against 12–15% for tools and MCP: roughly seven times as often.

The consistency of the difference is what stands out and it affirms an approach I've had for some time when writing any kind of program using LLMs. I think they operate best when there is a deterministic sequence or pipeline between the input and output if an LLM is on either side. 

## Conclusion

In the case of the tool and MCP based approach, the model needs to decide each time on how to use the notation. For the skill, it has no choice, the expanded form is resolved independently of the model and is simply handed to it. Where the notation is resolved matters most - don't leave that to the LLM. The skill resolves it deterministically, in a program inside the harness, outside the judgement of the LLM, before the data crosses into an indeterminate processing layer. 

Make sure that the errors that you care about the most aren't the ones interpreted by an LLM.

This fits a thought I've had about using LLMs generally for some time as I've adopted them in my programming. All of this began when I worked out that I'd much rather write scripts for any deterministic functionality I want from skills, rather than rely upon the interpretation of a particular model reading one of my markdown files. Verification paints the boundaries of the square that an LLM should fit into with repeatable criteria. So those are the two techniques I have surfaced for myself through this exercise - pick the most deterministic programming option for integrating with LLMs and verify with evals.

The notation pattern itself is a useful complement to RAG. I can see it being handy for organisations that have extensible agent-harnesses and need to reliably refer to data that is described with fine-grained precision or that might need to change more frequently than the RAG pattern allows for.

These results were generated from one model - qwen3.8-27B. I have explained how to configure the project to be run against other models. They're evidence for the pattern rather than a guarantee of it. 

For everything that we gain from using LLMs, the fact that we need to perform eval testing for every different model is an obvious point of friction with having an easy life. These evals took me around 60 hours to run exhaustively, whereas the other parts of the system are much faster to test. I would also consider how to structure a system using an LLM to make it friendly for continuous deployment - I would want to ensure that the build tempos for LLM related artifacts are separate and do not slow the builds of other parts of the system.

I have a demonstrated preference for open and local models like qwen3.8-27B, although I have used Opus 5.5 to help me write the project and form views. Besides the fact that I wouldn't want to use the model assisting me to test the same model I am evaluating, I have hopes for using open models generally - if they are hosted locally, even better.

### Footnotes

[^cc-@]: For pi, the file path is referenced as a @path in the text of the context then passed to the LLM, which [decides whether to use a file read tool to open it](https://github.com/earendil-works/pi/blob/main/packages/coding-agent/src/core/tools/path-utils.ts). For Claude Code, the harness finds the notation and [includes the file's contents in the context if it's an appropriate size](https://code.claude.com/docs/en/common-workflows#reference-files-and-directories), sending the full file contents to the model. 
[^cc-weather-attribution]: The Australian observations are the Bureau of Meteorology's, obtained through NOAA's GHCN-Daily.
[^cc-prefix-caching]: See https://developers.cloudflare.com/workers-ai/features/prompt-caching and https://docs.vllm.ai/en/stable/design/prefix_caching/
[^cc-agent-harness-context-differences]: pi sends an OpenAI-style chat request with the system prompt as the first message (role `system`), whereas Claude Code sends an Anthropic Messages request with the system prompt in a separate top-level `system` field.
    - System prompt size: about 2.7k characters in pi, about 6.2k in Claude Code.
    - Extra content: Claude Code adds `<system-reminder>` blocks inside the user's message, ahead of the user's text; pi sends the user's text alone.
[^cc-agent-harness-skill-differences]:
    - pi adds each skill's name, description and path to the system prompt, and the model loads `SKILL.md`; `/skill:name` forces it ([pi skills](https://github.com/earendil-works/pi/blob/main/packages/coding-agent/docs/skills.md)).
    - Claude Code lists available skills in a system message ("The following skills are available for use with the Skill tool"), and the model loads one by calling the `Skill` tool; typing `/name` invokes it ([Claude Code skills](https://code.claude.com/docs/en/skills)).

    **The programming lifecycle calling to scripts in the skill (hooks) for the injection **

    - Pi uses TypeScript "extensions" ([dataset.ts](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/skill/harnesses/pi/dataset.ts)) that run in-process and register handlers on the `session_start` and `before_agent_start` hooks. The `before_agent_start` handler returns a message that pi appends to the conversation ([pi extensions](https://github.com/earendil-works/pi/blob/main/packages/coding-agent/docs/extensions.md)). So that's the insertion point for pi.
    - Claude Code uses shell commands configured in `settings.json` ([example](https://github.com/nicholasf/notations-in-prompts/blob/main/dataset/skill/harnesses/claude-code/settings.example.json)) on the `SessionStart` and `UserPromptSubmit` hooks; their output becomes "additional context" ([Claude Code hooks](https://code.claude.com/docs/en/hooks)) for the injection.
[^cc-xml-for-agents]: See https://www.anthropic.com/research/effective-context-engineering-for-ai-agents and https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices#structure-prompts-with-xml-tags
