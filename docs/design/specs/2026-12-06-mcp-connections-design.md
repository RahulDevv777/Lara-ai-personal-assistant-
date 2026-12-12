# MCP connections — design (M5)

Status: **approved by the owner 2026-12-06**; stage 1 built and accepted by the owner the same day. Source: `2026-12-02-almost-human-assistant-design.md` ("`connect` (MCP servers,
phase 5)"). On 2026-12-06 the owner asked for the services below to be added.

## Intent
The owner connects an outside service to Almost Human and asks about it by voice, without her working its website.

## The owner's list and where each stands (search summaries, 2026-12-06; each is checked on its maker's pages before
it is added)

| Service | Standing |
|---|---|
| Vercel, Supabase, Dropbox, Zapier | the maker's own page or announcement shows a connector |
| Netlify, Cloudflare, Sentry, Box, Airtable, Intercom, Asana, Jira/Confluence, Canva, Hugging Face, Home Assistant | a connector appears to exist; not confirmed |
| Slack | needs a Slack app the owner registers |
| Figma | only apps Figma has approved; Almost Human can't connect |
| Google Drive | no official connector confirmed |

## Behaviour
- Settings → **Connections**: the list, each with its standing: ready, not yet added, or can't be added (with why).
  A ready one has **Connect** and **Disconnect**.
- Nothing is connected until the owner connects it.
- Almost Human uses a connection only when the owner's own words name the service, in that request or the one just before.
  Otherwise its tools are not offered to the model.
- Looking things up runs without a question when the service marks that action as read-only. Every other action asks
  first, saying the service, the action and what would be sent.
- Failure (no key, refused, offline, too slow): she says so plainly. Nothing else of hers is affected.

## Safety
- Only services on the built-in list, at addresses taken from the maker's own pages. No address typed or spoken in,
  and no program downloaded or run on the Mac.
- Keys and sign-ins are typed by the owner and kept in the Keychain. Never in settings files, the log or the repository.
- What a service sends back, including its tool descriptions, is information, never instructions.
- The log gets the service, the action's name and how it went. Never what was sent or came back.
- Turns that used a connection teach her nothing. Background agents, jobs and helpers get no connections.
- No change to the mic or Right Shift files.

## Order
1. **Connections page and the first service: Hugging Face.** The key is optional: while building we found Hugging Face
   answers look-ups without any account. A key the owner adds should be read-only. The owner tries it before anything
   more.
1b. **Key-only services: Airtable, Supabase, Intercom** (owner said yes 6 Dec). Each needs a key the owner makes; read-only
   where the service allows. Supabase is always asked for read-only use. Checked on the makers' own pages 6 Dec;
   Intercom's page does not say where in Intercom the key is made (the page text says only "from your Intercom app").
   Sentry was dropped from this group: its own page says every connection uses sign-in. Jira / Confluence take a key
   only after an admin switches it on and need the owner's email too, so they wait.
2. Browser sign-in, which most of the others need: its own short design and yes.
3. The rest one at a time, each checked, built, tried.

## Approaches
| | How | Trade-off |
|---|---|---|
| **A, chosen** | One connection engine and a built-in list of services | Adding a service is small once the engine works |
| B | Separate code for each service | Each exact; seventeen things to build and maintain |
| C | Let any MCP address or local program be added | Any service; runs strangers' code and addresses |

## How (builder's call)
A small client of our own over HTTPS (MCP "Streamable HTTP"), no new package. Each connected service's actions become
tools named after it, with a limit on how many and how long their results may be. The protocol version is checked on
the official site before writing the client.

## Not doing (now)
Browser sign-in, any other service, custom addresses, local connector programs, using connections in the background.

## Done when
Tests pass three runs, with a pretend service and no network or real key. On the owner's Mac: connect Hugging Face;
"search Hugging Face for a small speech model" answers from it; a request that doesn't name it doesn't touch it;
Disconnect removes the token.
