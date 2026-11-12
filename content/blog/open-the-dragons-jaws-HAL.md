+++
date = '2026-10-30T07:48:25+11:00'
draft = true
title = "Open the Dragon's Jaws HAL"
+++

For the last year or so, I've been working on building a roleplaying campaign management system that I've dubbed "yggd" (as in Yggrasil from Norse mythology). I have reached a stage where I want to blog a bit more about some of the technical aspects I've been facing into. The product itself isn't released yet. This post is to paint a grounding picture of it that I can refer to for future posts. It's also, slightly, an AI opinion piece. I've written to expose the technical details early on and to end with positing my view of developing with AI. The second category is perhaps the hardest one to articulate, given how many aspects of work and general life that AI is coming to effect. 

My reasons for pursuing yggd. I wanted to ...

* build a specific type of tool for roleplaying with my friends 
* experiment with the idea of how productive AI based engineering could make one senior programmer.  
* on a related note, experience building all aspects of a product from end to end; rather than just specializing in the backend or on leadership or architecture. So, FE design, feature planning, etc. etc..
* learn more about AI - MCP, RAG, semantic search, etc.. 

It's also been a collision course with the larger topic of AIs appearing in workplaces, our news and politics.  

The sections below reflect this introduction of layers. The reason I am introducing it now, before it's finished, is because I am finding interesting technical subject matter that I'd like to post about as I go. I intend to write about a few things I'm doing in finishing yggd and will be referring back to this post as a basis to explain what it is. 

To be clear, yggd isn't finished or running in production but it is functioning and currently self-hosted. I use it to build content for the campaign I GM and will be asking my friends to consider adopting it in the future for our roleplaying sessions. 

I've been building yggd for over a year of a weekend or during gaps between contracts. For various personal reasons I've welcomed a lot of time at my desk, playing music, exploring technology and building something. 

I haven't decided what I will do with it once it is complete. I might commercialise it. I might open source it. I will certainly maintain it for my own use. There's a further idea attached to it, that would be a second stage of work, that I have considered. I will say that I've found a lot of joy and satisfaction in approaching building with this attitude. It's been especially refreshing to build and engage with technology while certain chorus lines sing the hymns of the end of making things ourselves.

I began using it with Claude 3.7 last year. It's been interesting to watch the technology evolve since then, from early stages when Anthropic's frontier models clearly couldn't handle some wider programming tasks to where things are now. I also have the hardware to run models at home, to some degree, and I think has been helpful in forming an opinion about AI generally. 

Spoiler - I'm not a fan of the companies currently pushing frontier models and Godlike arguments for super-intelligence. I am a fan of open and local LLMs that complement human abilities rather than seeking to replace them.

## What yggd does 

For "MVP" yggd will generate a guidebook to a campaign that a Games Master will run with their players. It has distinct roles for a GM, Player and Viewer. AI is optional but, if turned on, an assistant will help users generate or locate content. There's more to it than this but this is enough to understand its purpose. If you've ever played a roleplaying campaign you'll probably have an idea what it's doing when I tell you that you can use it to model fictional worlds and query them. 

Players will log into yggd and use it to write the biography of their characters or explore the world their GM has defined. They might use it to spend some time reading about mythology. They might be taking a walk and use MCP to run a semantic search query about the particular history of something in the fictional world.

GMs will use it to build content around the world and campaign they are creating, particularly around session planning. The database layer has models and strategies for modelling a fictional world - locations, items, events, encounters, creatures, etc..  

Visitors will just be able to follow what is happening in a particular campaign if they can't play.

An inbuilt CMS, a specific shape to the data to model a world that is also extensible, functionality around information access and game secrets, have been built, etc..

The base data model is extensible via JSON schema to suit specific roleplaying ruleset. On that note, out of the box, the default ruleset is none - it's purely a content schema served by APIs, RBAC and various features that complement this purpose.  


## Building Features 



## Using Shaun of the Dead as an internal dataset

As a development dataset I have used [Shaun of the Dead](https://en.wikipedia.org/wiki/Shaun_of_the_Dead). It's how I build and model and query a world. It was a deliberate choice to take a contemporary setting rather than a traditionally fantastic one (such as Lord of the Rings) as the system itself needs to cope with different roleplaying systems. 


## The yggd stack 

Yggd uses a React 19 frontend with a GraphQL and MCP backend, following a version of [The Clean Architecture](https://blog.cleancoder.com/uncle-bob/2012/08/13/the-clean-architecture.html). The APIs are written in Node. Satellite tools and services are written in Python. The database is Postgres. A much earlier version of the backend was written in Go, which I ended up putting away due to lagging MCP support. So, Typescript from FE to BE, with a particular server provisioning tool and other tools in Python. 

CI is running on Github Actions, with a locally hosted runner using Fedora Server running on an old gaming server in my apartment. My internally hosted LLM is currently [qwen-3.8-27B](https://huggingface.co/Qwen/Qwen3.8-27B), which runs on a WSL Ubuntu 24 using an RTX-4090.

Some further aspects:

* The GraphQL stack uses [Pothos](https://pothos-graphql.dev/) to define its schemas and [Yoga](https://the-guild.dev/graphql/yoga-server) as the GraphQL engine, mostly out of a desire to experiment with something different to [Apollo](https://www.apollographql.com/).
* I run a tailnet via tailscale.com's excellent VPN product and use Cloudflare's tunneling protocol so my Github Actions (GA) pipeline can have a distinct job which runs on a self-hosted runner and uses internally hosted LLMs (Ollama, Qwen).  
* My self-hosted GA runner also acts as a user facing server (for now), which runs yggd on Fedora server using [podman](https://podman.io/) instead of [docker](https://www.docker.com/). *
* I use [Clerk](https://clerk.com/) as my SSO portal, mostly because it integrates closely with Discord out of the box. It's been working well, although it has an idiosyncracy of invalidating a token after 1 minute, which has required a little bit of thinking on my side when considering token lifetimes and call orders between the FE and BE. 
* It has four distinct schemas at a db level -  account, campaign, ingame and rpg-system. 

For my agentic practices, I have built a set of skills I use and have [blogged about them previously](https://nicholasf.dev/blog/building-an-agentic-workflow-notes-from-an-experiment/). I specifically rely on defining tasks working with a primary agent via a CLI harness (predominantly, Claude Code). The task will often reflect an ADR or a feature document and will contain a [level of difficulty and time estimate](https://github.com/nicholasf/track-tasks-skill#estimate-time) that helps me to understand how to delegate it to other LLMs on my network. I am finding myself using qwen more and more where I might have relied on Claude, although I generally follow the principle that I assign harder work to Claude and easier work to local models. My primary agent reviews any work that is finished. 

I might have used something like [Beads](https://github.com/gastownhall/beads) and looked into "software factory" approaches before selecting my own. I decided that I wanted to build with the simplest agentic model I could understand, to begin with, and I think this has paid off. 

I'm not sure where I will finally deploy yggd, when I am ready to move it from my own home lab to the cloud. A lot will depend on AI pricing. An obvious cost parameter will be LLM hosting. I have considered the major cost prices. It's currently designed to run as persistent container using a statically hosted asset representing the FE (no SSR). My only limiting factor, really, is where and how I will access LLMs. 

## Yggd as a product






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
