```python
"""Minimal LangChain example against the Nimbus Free AI endpoint."""
import os

from dotenv import load_dotenv
from langchain_openai import ChatOpenAI
from langchain_core.prompts import ChatPromptTemplate

load_dotenv()  # expects NIMBUS_API_KEY in .env

llm = ChatOpenAI(
    model="nimbus-2-mini",
    base_url="https://api.nimbusfree.ai/v1",
    api_key=os.environ["NIMBUS_API_KEY"],
    temperature=0.2,
)

prompt = ChatPromptTemplate.from_messages([
    ("system", "You are a terse assistant."),
    ("human", "{question}"),
])

chain = prompt | llm

if __name__ == "__main__":
    out = chain.invoke({"question": "Summarize attention in one paragraph."})
    print(out.content)
```
