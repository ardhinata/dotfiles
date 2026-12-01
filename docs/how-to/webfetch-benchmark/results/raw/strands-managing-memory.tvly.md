# https://strandsagents.com/docs/user-guide/sdk/memory/managing-memory/

# Control what your agent remembers

Once a [memory manager is attached to an agent](https://strandsagents.com/docs/user-guide/sdk/memory/overview/), the manager decides what the agent reads and writes across the stores you give it. Recall and injection are on by default; this page covers turning on writes, tuning each of the three jobs, reaching memory programmatically, and backing it with your own store.

Writing is opt-in, and comes in two modes:

- **The `add_memory` tool** lets the agent decide what to save. Enable it on the manager with .`add_tool_config=TrueaddToolConfig: true`
- **Automatic extraction** captures memories from the conversation without tool call. Enable it on a writable store, where it runs every 5 turns by default using your agent’s model.

`from strands import Agent from strands.memory import MemoryManager from strands.vended_memory_stores import BedrockKnowledgeBaseStore store = BedrockKnowledgeBaseStore( name="preferences", writable=True, extraction=True, # capture memories from the conversation, every 5 turns config={"knowledge_base_id": "KB123", "data_source_type": "CUSTOM", "data_source_id": "DS456"}, ) agent = Agent( memory_manager=MemoryManager( stores=[store], add_tool_config=True, # let the agent save memories itself ), ) import { Agent, BedrockModel } from'@strands-agents/sdk' import { BedrockKnowledgeBaseStore } from'@strands-agents/sdk/vended-memory-stores/bedrock-knowledge-base' conststore=newBedrockKnowledgeBaseStore({ name: 'preferences', writable: true, extraction: true, // capture memories from the conversation, every 5 turns config: { knowledgeBaseId: 'KB123', dataSourceType: 'CUSTOM', dataSourceId: 'DS456' }, }) constagent=newAgent({ model: newBedrockModel(), memoryManager: { stores: [store], addToolConfig: true, // let the agent save memories itself }, })`

## Stores

[Section titled “Stores”](#stores)

A manager can own several stores at once, which keeps multi-tenancy out of your application code. A single agent can query personal, team, and organization knowledge together, with each store scoped to its own tenant:

`from strands import Agent from strands.memory import MemoryManager # personal and team are two MemoryStore instances, each scoped to its own tenant. agent = Agent(memory_manager=MemoryManager(stores=[personal, team])) import { Agent, BedrockModel } from'@strands-agents/sdk' import { BedrockKnowledgeBaseStore, type BedrockKnowledgeBaseConfig, } from'@strands-agents/sdk/vended-memory-stores/bedrock-knowledge-base' // Build the connection once, vary only name and scope per store. constconnection:BedrockKnowledgeBaseConfig= { knowledgeBaseId: 'KB123', dataSourceType: 'CUSTOM', dataSourceId: 'DS456', } constpersonal=newBedrockKnowledgeBaseStore({ name: 'personal', description: 'Knowledge specific to this user.', writable: true, scope: 'user-abc', config: connection, }) constteam=newBedrockKnowledgeBaseStore({ name: 'team', description: 'Shared team knowledge.', scope: 'team-xyz', config: connection, }) constagent=newAgent({ model: newBedrockModel(), memoryManager: { stores: [personal, team] }, })`

Each store carries its own identity and behavior:

| Field | Purpose |
|---|---|
| `name` | Unique identifier, used to target the store from tools and the programmatic API. |
| `description` | Human-readable summary, surfaced in the memory tool descriptions so the model knows what each store holds. |
| `max_search_resultsmaxSearchResults` | Default result cap per search when a caller does not pass one. The manager falls back to `3` if neither is set. |
| `writable` | Whether the store accepts writes. |

The manager attaches each store’s `name` to its results, so the model and your code can tell which store produced each entry and target follow-up queries.

## Memory Tools

[Section titled “Memory Tools”](#memory-tools)

The manager can register two tools the agent can call during the loop, both configurable. `search_memory` is registered for you; `add_memory` is opt-in:

`from strands import Agent from strands.memory import MemoryManager from strands.memory.types import MemoryAddToolConfig, MemoryToolConfig agent = Agent( memory_manager=MemoryManager( stores=[store], search_tool_config=MemoryToolConfig( name="recall", description="Look up what you remember about the user.", ), # opt in, and return as soon as writes dispatch instead of awaiting them add_tool_config=MemoryAddToolConfig(wait_for_writes=False), ), ) import { Agent, BedrockModel } from'@strands-agents/sdk' import { BedrockKnowledgeBaseStore } from'@strands-agents/sdk/vended-memory-stores/bedrock-knowledge-base' conststore=newBedrockKnowledgeBaseStore({ name: 'preferences', config: { knowledgeBaseId: 'KB123' }, }) constagent=newAgent({ model: newBedrockModel(), memoryManager: { stores: [store], searchToolConfig: { name: 'recall', description: 'Look up what you remember about the user.', }, // add_memory: opt in, and return as soon as writes dispatch instead of awaiting them addToolConfig: { waitForWrites: false }, }, })`

`search_memory` lets the agent recall knowledge on demand. Rename or re-describe it through its config, or turn it off. When the manager owns multiple stores, their names and descriptions are folded into the tool description so the model can target a specific store by name or search them all.

`add_memory` lets the agent write new memories. Enable it to allow writes to your writable stores, or pass a config to scope it to specific ones. By default it waits for writes so it can report failures back to the model. The fire-and-forget option returns as soon as writes are dispatched, so a slow backend never blocks the agent loop. This tool can only target stores implementing `addadd`

## Context Injection

[Section titled “Context Injection”](#context-injection)

Injection searches memory before a model call and folds the top results into the prompt, so relevant knowledge is present on every turn. It is **on by default**: the manager injects on a fresh user turn, retrieves up to 5 entries, derives the query adaptively from the latest user message, and renders the results as a block. Turn it off by disabling the injection config.

The injected text is **ephemeral by design**: it augments the model input for a single call and never persists into the durable conversation or session.

Customize retrieval, timing, and formatting with a config object:

``from strands import Agent from strands.memory import MemoryManager from strands.memory.types import MemoryInjectionConfig agent = Agent( memory_manager=MemoryManager( stores=[store], injection=MemoryInjectionConfig( trigger="everyTurn", # inject before every model call max_entries=3, format=lambda context: "\n".join(f"- {entry.content}"for entry in context.entries), ), ), ) import { Agent, BedrockModel, type MessageData } from'@strands-agents/sdk' import { BedrockKnowledgeBaseStore } from'@strands-agents/sdk/vended-memory-stores/bedrock-knowledge-base' conststore=newBedrockKnowledgeBaseStore({ name: 'preferences', config: { knowledgeBaseId: 'KB123' }, }) constagent=newAgent({ model: newBedrockModel(), memoryManager: { stores: [store], injection: { // 'userTurn' (default), 'everyTurn', or a predicate over the conversation trigger: ({ messages }) => messages.length>=4, maxEntries: 3, query: ({ messages }: { messages:MessageData[] }) => { constblock= messages.at(-1)?.content[0] return block &&'text'in block ? block.text :undefined }, format: ({ entries }) => entries.map((entry) =>`- ${entry.content}`).join('\n'), }, }, })``

- `trigger` accepts `'userTurn'` (the default, inject only on a fresh user ask), `'everyTurn'` (inject before every model call, for autonomous agents), or a predicate: a function that receives the injection context and returns whether to inject this call.
- caps how many entries are retrieved and injected.`max_entriesmaxEntries`
- `query` overrides the adaptive default with your own query logic. Return an empty value to skip injection for this call.
- `format` renders the retrieved entries. The default emits an escaped block; a custom formatter that emits markup owns its own escaping.

Injection fails open: if the search fails or a callback throws, the manager logs it and proceeds with the model call uninjected. The agent runs without the memory context rather than erroring, so a backend outage degrades silently.

### The injection engine is generic

[Section titled “The injection engine is generic”](#the-injection-engine-is-generic)

Memory injection is built on a reusable engine. For non-memory context (a clock, a sandbox descriptor, a fixed reminder), the same mechanism is exposed as the [`ContextInjector`](https://strandsagents.com/docs/user-guide/sdk/plugins/context-injector/) vended plugin: supply a render callback and it folds the result into the model input the same way.

## Automatic Extraction

[Section titled “Automatic Extraction”](#automatic-extraction)

Extraction captures memories from the conversation automatically, instead of relying on the agent to call the `add_memory` tool. Enable it on a writable store:

`from strands.vended_memory_stores import BedrockKnowledgeBaseStore # Set extraction on the store at construction; True uses the defaults. store = BedrockKnowledgeBaseStore( name="preferences", writable=True, extraction=True, config={"knowledge_base_id": "KB123", "data_source_type": "CUSTOM", "data_source_id": "DS456"}, ) import { BedrockKnowledgeBaseStore } from'@strands-agents/sdk/vended-memory-stores/bedrock-knowledge-base' conststore=newBedrockKnowledgeBaseStore({ name: 'preferences', writable: true, extraction: true, // extract every 5 turns with a ModelExtractor config: { knowledgeBaseId: 'KB123', dataSourceType: 'CUSTOM', dataSourceId: 'DS456' }, })`

With defaults, extraction runs every 5 turns. For a store that implements only `addaddModelExtractor` to distill facts from the conversation; a store that implements `add_messagesaddMessages`[Custom Stores](#custom-stores).

### Triggers and extractors

[Section titled “Triggers and extractors”](#triggers-and-extractors)

An extraction config has two parts. A **trigger** decides *when* extraction runs; an **extractor** decides *how* messages become entries:

`from strands.models import BedrockModel from strands.memory.extraction.triggers import InvocationTrigger from strands.memory.extraction.types import ExtractionConfig from strands.memory.extraction.model_extractor import ModelExtractor from strands.vended_memory_stores import BedrockKnowledgeBaseStore store = BedrockKnowledgeBaseStore( name="preferences", writable=True, extraction=ExtractionConfig( trigger=InvocationTrigger(), # after every turn, not every 5 extractor=ModelExtractor( model=BedrockModel(model_id="us.anthropic.claude-haiku-4-5-20251001-v1:0"), # cheaper than the agent's system_prompt="Extract durable user preferences as discrete facts.", ), ), config={"knowledge_base_id": "KB123", "data_source_type": "CUSTOM", "data_source_id": "DS456"}, ) import { InvocationTrigger, ModelExtractor, BedrockModel } from'@strands-agents/sdk' import { BedrockKnowledgeBaseStore } from'@strands-agents/sdk/vended-memory-stores/bedrock-knowledge-base' conststore=newBedrockKnowledgeBaseStore({ name: 'preferences', writable: true, extraction: { trigger: newInvocationTrigger(), // after every turn, not every 5 extractor: newModelExtractor({ model: newBedrockModel(), // a cheaper model than the agent's to cut cost systemPrompt: 'Extract durable user preferences as discrete facts.', }), }, config: { knowledgeBaseId: 'KB123', dataSourceType: 'CUSTOM', dataSourceId: 'DS456' }, })`

The `ModelExtractor` distills messages into discrete facts with a model call. It uses `agent.aux_modelagent.auxModeladd_messagesaddMessages`

Two triggers ship with the SDK. `InvocationTrigger` runs after every turn, `IntervalTrigger` runs every N turns. For a custom trigger, extend `ExtractionTrigger`. A trigger registers a hook on the agent and calls `fire()` when extraction should run. Tying it to agent state can let a tool decide the moment, rather than extracting on a turn cadence:

`from strands.memory.extraction.types import ExtractionConfig, ExtractionTrigger, ExtractionTriggerContext from strands.hooks import AfterInvocationEvent from strands.vended_memory_stores import BedrockKnowledgeBaseStore classCustomTrigger(ExtractionTrigger): name ="custom-trigger" defattach(self, context: ExtractionTriggerContext) -> None: # Extract only after a tool has flagged extraction. defmaybe_fire(event: AfterInvocationEvent) -> None: if context.agent.state.get("extract"): context.fire() context.agent.add_hook(maybe_fire, AfterInvocationEvent) store = BedrockKnowledgeBaseStore( name="preferences", writable=True, extraction=ExtractionConfig(trigger=CustomTrigger()), config={"knowledge_base_id": "KB123", "data_source_type": "CUSTOM", "data_source_id": "DS456"}, ) import { ExtractionTrigger, AfterInvocationEvent } from'@strands-agents/sdk' importtype { ExtractionTriggerContext } from'@strands-agents/sdk' // Extract only after a tool has flagged extraction classCustomTriggerextendsExtractionTrigger { readonlyname='custom-trigger' attach(context:ExtractionTriggerContext):void { context.agent.addHook(AfterInvocationEvent, () => { if (context.agent.appState.get('extract')) { context.fire() } }) } }`

`fire()` runs the save in the background and returns immediately, so a trigger never blocks the agent loop. A trigger that never fires never extracts; for a guaranteed final write regardless of triggers, use the manager’s flush method.

Extraction is at-least-once: a failed batch is retried, so the same entry may be written more than once. A store used with extraction should tolerate duplicate writes (the manager tracks a high-water mark per store, so a successful batch is never re-extracted).

### Flushing pending writes

[Section titled “Flushing pending writes”](#flushing-pending-writes)

Extraction writes run in the background and are not awaited by the agent loop, so the most recent turn may not be saved yet when the agent responds. The manager’s flush method closes that gap. It forces every store to save its buffered messages, even a store whose trigger has not fired this turn or one currently backed off, and awaits all of those writes (including any that start while it waits). Awaiting it as part of a graceful shutdown guarantees nothing in the buffer is lost.

When to call it differs by SDK:

Whether you need to flush manually depends on how you call the agent:

- **`agent(...)`** (the synchronous call) runs each invocation in its own event loop. Closing that loop would cancel in-flight background saves, so this path awaits a flush after every invocation. Writes already persist by the time the call returns, and you never flush manually.
- **`agent.invoke_async(...)`** and **`agent.stream_async(...)`** share your own long-lived event loop and do not flush. Extraction stays on its trigger cadence, so flush yourself at a shutdown boundary before the loop closes:

`# After driving the agent with invoke_async / stream_async, before the loop closes. await memory_manager.flush()`

`await agent.shutdown_async()` (or the synchronous `agent.shutdown()`) does the same flush through the agent, and scoping the agent with `async with agent:` runs that shutdown when the block exits, including on a thrown error:

`asyncwith agent: await agent.invoke_async("Summarize the conversation so far") # agent.shutdown() runs here as the scope exits, flushing pending memory`

The agent loop never flushes for you, on any call path. Await `flush()` as part of a graceful shutdown and every outstanding write lands before the process exits; skip it and the last turns’ background writes are dropped:

`// At a shutdown boundary you control, before the process exits. process.on('beforeExit', async () => { await memoryManager.flush() })`

`await agent.shutdown()` does the same flush through the agent, and binding the agent with `await using` runs that shutdown when the scope exits, including on a thrown error:

`await usingagent=newAgent({ model, memoryManager }) await agent.invoke('Summarize the conversation so far') // agent.shutdown() runs here as the scope exits, flushing pending memory`

This protects a graceful shutdown. A process killed without one (crash, `SIGKILL`, hard timeout) can still lose the last unsaved turn, since the flush never runs; a more frequent trigger narrows that window. Do not call `flush()` after every turn alongside a periodic trigger, since that forces a save each time and defeats the trigger’s schedule.

## Programmatic Access

[Section titled “Programmatic Access”](#programmatic-access)

You can search and write directly on the memory manager, outside the agent loop. Both methods target all relevant stores by default, or a subset by name:

`from strands.memory.types import MemoryAddOptions, MemorySearchOptions # Search every store, or a subset by name. all_results =await memory_manager.search("travel plans") scoped =await memory_manager.search( "travel plans", MemorySearchOptions(stores=["personal"], max_search_results=5), ) # Write to writable stores, with metadata. await memory_manager.add( "Prefers aisle seats", MemoryAddOptions(stores=["personal"], metadata={"category": "travel"}), ) // Search every store, or a subset by name. constall=await memoryManager.search('travel plans') constscoped=await memoryManager.search('travel plans', { stores: ['personal'], maxSearchResults: 5, }) // Write to writable stores, with metadata. await memoryManager.add('Prefers aisle seats', { stores: ['personal'], metadata: { category: 'travel' }, })`

Partial failures are handled per method. `search` logs and skips any store that fails, returning whatever the rest produced. `add` validates the target stores first, then raises an aggregate error if any write fails, so a failed write is never silent.

## Custom Stores

[Section titled “Custom Stores”](#custom-stores)

Use the memory manager with any backend by implementing the `MemoryStore` interface. Only `search` is required; add an `add` method to make the store writable, and a tool method to expose backend-native tools alongside the manager’s:

A store implements the config attributes (`name`, `writable`, and so on) plus an async `search`, and optionally `add`, `add_messages`, and `get_tools`:

`from strands.memory.types import MemoryEntry, SearchOptions classInMemoryStore: name ="preferences" description ="User preferences and stable facts." max_search_results =None writable =True extraction =None def__init__(self) -> None: self._entries: list[str] = [] asyncdefsearch(self, query: str, options: SearchOptions |None=None) -> list[MemoryEntry]: limit = (options and options.max_search_results) or3 matches = [content for content inself._entries if query in content] return [MemoryEntry(content=content) for content in matches[:limit]] asyncdefadd(self, content: str, metadata: dict|None=None) -> None: self._entries.append(content) store = InMemoryStore()`

A store implements `search`, and optionally `add`, `addMessages`, and `getTools`:

`importtype { MemoryStore, MemoryEntry, SearchOptions } from'@strands-agents/sdk' classInMemoryStoreimplementsMemoryStore { readonlyname='preferences' readonlywritable=true privatereadonly_entries:string[] = [] asyncsearch(query:string, options?:SearchOptions):Promise<MemoryEntry[]> { constlimit= options?.maxSearchResults ??3 returnthis._entries .filter((content) => content.includes(query)) .slice(0, limit) .map((content) => ({ content })) } asyncadd(content:string):Promise<void> { this._entries.push(content) } }`

A store exposes two write paths, and which ones it implements decides how it can be written to:

- `add` takes a single piece of content. It backs the `add_memory` tool, the programmatic `add` method, and extraction that distills facts client-side with a `ModelExtractor`.
- takes a batch of raw conversation messages. It backs`add_messagesaddMessages`**server-side extraction**: the manager hands the filtered message batch straight to this method with no client-side model call, so the backend does the distillation itself. The batch preserves the conversation’s role structure.

A store can implement either path or both. The following store extracts server-side, delegating to `my_backend`, a stand-in for your managed backend’s client:

`from strands.memory.types import AddMessagesContext, MemoryEntry, SearchOptions from strands.types.content import Message classServerSideStore: name ="preferences" description ="User preferences and stable facts." max_search_results =None writable =True extraction =True# extract every 5 turns; no extractor, so add_messages is used asyncdefsearch(self, query: str, options: SearchOptions |None=None) -> list[MemoryEntry]: returnawait my_backend.retrieve(query, options and options.max_search_results) # The manager hands the raw message batch here; the backend extracts server-side. asyncdefadd_messages( self, messages: list[Message], context: AddMessagesContext |None=None ) -> None: await my_backend.ingest_conversation(messages) importtype { MemoryStore, MemoryEntry, SearchOptions, MessageData, AddMessagesContext, } from'@strands-agents/sdk' classServerSideStoreimplementsMemoryStore { readonlyname='preferences' readonlywritable=true // Extract every 5 turns; no extractor, so the manager calls addMessages. readonlyextraction=true asyncsearch(query:string, options?:SearchOptions):Promise<MemoryEntry[]> { return myBackend.retrieve(query, options?.maxSearchResults) } // The manager hands the raw message batch here; the backend extracts server-side. asyncaddMessages( messages:MessageData[], context?:AddMessagesContext ):Promise<void> { await myBackend.ingestConversation(messages) } }`

For a reference implementation backed by a managed service, see the [Bedrock Knowledge Base store](https://strandsagents.com/docs/user-guide/sdk/memory/bedrock-knowledge-base/), which extracts client-side.

## Best Practices

[Section titled “Best Practices”](#best-practices)

- **Choose how the agent reads.** The `search_memory` tool lets the model pull knowledge when it judges it needs it; injection guarantees relevant context on every user turn. They compose: enable both for a guaranteed baseline plus on-demand depth.
- **Match extraction cadence to cost.** An every-turn trigger with a model extractor means a model call per turn. That is a token cost, not a latency cost, since extraction runs in the background; an interval trigger lowers it, and turns skipped between runs are still captured when the trigger next fires.
- **Scope stores for multi-tenancy.** Give each tenant its own scoped store rather than mixing knowledge in one (see [Bedrock Knowledge Base](https://strandsagents.com/docs/user-guide/sdk/memory/bedrock-knowledge-base/)).
- **Give the agent context.** Add a meaningful description to each store, so the agent knows what type of knowledge each store contains.
- **Tolerate duplicate writes** in custom stores used with extraction, since failed batches are retried.

## How Memory Relates to Other Strands Constructs

[Section titled “How Memory Relates to Other Strands Constructs”](#how-memory-relates-to-other-strands-constructs)

Three SDK features manage different kinds of state; memory is the one that crosses sessions:

- [Session management](https://strandsagents.com/docs/user-guide/sdk/agents/session-management/) persists the full conversation so an agent can resume where it left off.
- [Conversation management](https://strandsagents.com/docs/user-guide/sdk/agents/conversation-management/) keeps the conversation within the model’s context window during a session.
- **Memory** carries durable knowledge *across* sessions, without replaying past conversations.

## Related

[Section titled “Related”](#related)

- [Give your agent long-term memory](https://strandsagents.com/docs/user-guide/sdk/memory/overview/) - the memory hub: what the manager does and the stores it works with.
- [Test memory store](https://strandsagents.com/docs/user-guide/sdk/memory/test-memory-store/) - the zero-setup vended `MemoryStore` backed by a local JSON file, for prototyping and testing.
- [File memory store](https://strandsagents.com/docs/user-guide/sdk/memory/file-memory-store/) - the vended `MemoryStore` backed by the `Storage` interface, persisting knowledge as markdown files with topic-aware extraction.
- [Bedrock Knowledge Base store](https://strandsagents.com/docs/user-guide/sdk/memory/bedrock-knowledge-base/) - the vended `MemoryStore` backed by Amazon Bedrock Knowledge Bases.
- [Context Injector](https://strandsagents.com/docs/user-guide/sdk/plugins/context-injector/) - the generic injection plugin that memory injection builds on.

