+++
date = '2026-10-30T07:48:25+11:00'
draft = true
title = "Open the Dragon's Jaws HAL"
+++

This is the second time I've written this blog post. 

For the last year or so, I've been working on building a roleplaying campaign management system that I've dubbed "yggd". I've done it explicitly as a project to help me engage with the arrival of LLMs into commercial programming. It's been an experiment with the idea of one programmer building an entire system themselves, mostly by leveraging agentic practices. And, as it happens, I've been building something that I myself have found useful - which has been a very enjoyable experience as a programmer. It's also been a collision course with the larger topic of AIs appearing in workplaces, our news and politics - which has been equally dark to a certain degree. 

The sections below reflect this introduction of layers. The reason I am introducing now, before it's finished, is because I am finding interesting technical subject matter that I'd like to post about. So I want to use this post as a backdrop to explain the effort and project underlying things. I mostly want to expose technical topics as I keep my hand on contemporary toolsets, from working on particular technologies like MCP and RAG to agentic engineering practices. 

The chance to build a product from end to end has been particularly interesting to me and was, for a while, a topic a number of people were discussing. How much can one senior engineer build leveraging AIs? 

I also hold opinions about what AI is showing us about the world and our ourselves. I'm more reluctant here to blog too much. Some opinions will surface. 

## Yggd as a stack 

Yggd uses a React frontend with a GraphQL and MCP backend, following a version of The Clean Architecture. The APIs are written in Node. Satellite tools and services are written in Python. The database is Postgres. A much earlier version of the backend was written in Go, which I ended up putting away due to lagging MCP support. So, Typescript from FE to BE, with a particular server provisioning tool and other tools in Python. 

CI is running on Github Actions, with a locally hosted runner using Fedora Server running on an old gaming server in my apartment. My internally hosted LLM is currently [qwen-3.8-27B](https://huggingface.co/Qwen/Qwen3.8-27B), which runs on a WSL Ubuntu 24 using an RTX-4090.

Some further aspects:

* I use tailscale.com's excellent tailnet, which is how my GA pipeline can have a distinct job which runs on a self-hosted runner and uses internally hosted LLMs (Ollama, Qwen). 
* The GraphQL stack uses [Pothos](https://pothos-graphql.dev/) to define its schemas and [Yoga](https://the-guild.dev/graphql/yoga-server) as the GraphQL engine, mostly out of a desire to experiment with something different to [Apollo](https://www.apollographql.com/).
* I use Cloudflare tunneling to serve my stack to on a public address from a machine running Fedora server, where I've used [podman](https://podman.io/) instead of [docker](https://www.docker.com/). 

For my agentic practices, I have built a set of skills I use and have [blogged about them previously](https://nicholasf.dev/blog/building-an-agentic-workflow-notes-from-an-experiment/). I specifically rely on defining tasks working with a primary agent via a CLI harness (predominantly, Claude Code). The task will often reflect an ADR or a feature document and will contain a [level of difficulty and time estimate](https://github.com/nicholasf/track-tasks-skill#estimate-time) that helps me to understand how to delegate it to other LLMs on my network. I am finding myself using qwen more and more where I might have relied on Claude, although I generally follow the principle that I assign harder work to Claude and easier work to local models. My primary agent reviews any work that is finished. 

I might have used something like [Beads](https://github.com/gastownhall/beads) and looked into "software factory" approaches before selecting my own. I was very muchn


## Yggd as a product, engineered following AI practices


* god document

## AI as a matter of taste 







FWIW, this is the third approach I've had to writing this blog post.

It's coincided with a recently renewed interest in roleplaying (such as Dungeons and Dragons).

Around two years ago I sent an email to a group of high school and university friendship groups proposing that we begin playing Dungeons and Dragons again. Despite our busy professional lives, a subset of us agreed to give it a try again. I volunteered to DM a storyline that would be flexible with our timetables and that could be resolved with two or three playing sessions, to see how we felt about playing again. I received four yesses. I wanted to run a very simple campaign that would rely on the fundamentals of the game without trying anything too sophisticated - basic fantasy, dice rolling, simple fantasy types - so that my friends and I could return to a collective imaginative starting point that led us to enjoy the game in our earlier years. I dimly figured the idea of a village being threatened, a wider terrain of forests beyond the village for exploration and encounters, and a dragon lurking on an overshadowing mountain as the final antagonist. I decided to call the campaign "The Dragon Wants To Eat You". 

I bought a one-shot module from [The Arcane Library](https://www.thearcanelibrary.com/products/crypts-of-azarumme?srsltid=AYCX9vKQqghLKGOxS61lhnLcX56wh-Kzy0HyMRpAU-s0osWIp7ELK3AU) and decided to use The Forgotten Realms as a campaign setting, so minimal effort would be required from me. In our first session I asked my players to consider the map of Faerun. The party was positioned at Baldur's Gate and had received a letter calling them to cross the continent to ... yada yada yada, these are details that won't interest you. As a DM I suddenly had to invent all sorts of detail and remember all sorts of rules. I found myself asking Claude (version) if it ~~knew~~ had any data about The Forgotten Realms and D&D rules. It responded that it did and I began to use it extensively to help me generate detail and produce rule summaries that would have taken me some time to produce myself (time being precious). As a programmer I needed to engage with LLMs and learn how to leverage them. A few months later I had begun building a campaign management tool, dubbed "Yggd".

A campaign is a just, really, a series of storytelling sessions with a group of players where a plot arc is defined and carried out. A computer system could do cool things like record game events in a chronological order, depict a wider world, let players write biographies - basically act like a collectively defined book of different facts and pictures about a fantastic world someone could open on a Saturday afternoon after a week of work. 

Beyond that, I wanted to explore using AI to generate content under my guidelines. 

The strikethrough of "knew" in the previous paragraph needs explaining. As much as I've enjoyed building this system and as much as I've learned doing so to improve my skillset as a programmer, it's also brought me into contact with some of the darker aspects of using artificial intelligence and whatever we should call the subset of AI that includes LLMs, and especially frontier models by providers like Anthropic. Beyond the distaste for the politics and capitalism behind the frontier models, I also carry a resistance to attributing consciousness and personal identity to LLMs which carries through to how I use language with them. There's a slippage of using a pronoun the wrong way or attributing consciouness to a program that layers sophisticated algorithms over a large, distributed matrices of data that I constantly watch out for - for example, it's quite natural to use "it" to refer to a chair, but to use "you" to address a chair begins to personify it. So I don't want to say an LLM knows something and I feel a twinge of something when I personify it with a "you". 

Additionally, [while not being locked out of a spaceship's hull in the cold of space near Jupiter](https://www.youtube.com/watch?v=rVjglUnB13k), I've had many experiences with using LLMs that have made me worry about the general belief they are infallible and question the larger view the industry seems to be moving toward.

All of these competing elements feel stitched together into some sort of lumbering Frankenstein. So while I am about to blog about things like building a system that uses MCP and RAG, I want to call out this backdrop.

All of this is just to paint a backdrop for a group of 
