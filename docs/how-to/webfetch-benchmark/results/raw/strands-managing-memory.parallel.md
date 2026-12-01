Extracting content from 1 URL(s)...

Extracted 1 page(s)

Control what your agent remembers | Strands Agents
https://strandsagents.com/docs/user-guide/sdk/memory/managing-memory/

Excerpts:
  # Control what your agent remembers

Once a (https://strandsagents.com/docs/user-guide/sdk/memory/overview/) , the 
manager decides what the agent reads and writes across the stores you give it. 
Recall and injection are on by default; this page covers turning o...

Full content:
# Control what your agent remembers

Once a (https://strandsagents.com/docs/user-guide/sdk/memory/overview/) , the 
manager decides what the agent reads and writes across the stores you give it. 
Recall and injection are on by default; this page covers turning on writes, 
tuning each of the three jobs, reaching memory programmatically, and backing it 
with your own store.

Writing is opt-in, and comes in two modes:

* **The `add_memory` tool** lets the agent decide what to save. Enable it on the
manager with `add_tool_config=True` `addToolConfig: true` .
* **Automatic extraction** captures memories from the conversation without tool 
call. Enable it on a writable store, where it runs every 5 turns by default 
using your agent’s model.

* Python
* TypeScript

```
from strands import Agent from strands.memory import MemoryManager from 
strands.vended_memory_stores import BedrockKnowledgeBaseStore store = 
BedrockKnowledgeBaseStore( name = "preferences" , w...

