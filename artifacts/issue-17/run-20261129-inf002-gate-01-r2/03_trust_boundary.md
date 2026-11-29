# Trust boundary — r2

```mermaid
flowchart LR
  subgraph devPlane [Cursor user]
    Agent[Cursor agent]
  end
  subgraph githubPlane [GitHub]
    Connector[chatgpt-codex-connector bot review]
    Rules[Ruleset restrict updates]
    Checks[Two App checks]
  end
  subgraph reviewPlane [Review host]
    Fetch[Fetch git and review]
    Semantic[Semantic validator]
    Verify[Signature verifier]
    Merge[Merge with bypass_rules false]
  end
  subgraph adminPlane [Admin Windows user]
    Browser[GitHub browser session]
    OwnerKey[Owner attestation key and merge key]
  end
  Agent -->|developer token, no admin| githubPlane
  Connector -->|review object| Fetch
  Fetch --> Semantic
  Semantic --> Verify
  OwnerKey -->|signatures, not a GPT signature| Verify
  Verify --> Merge
  Merge --> Rules
  Browser -->|can edit ruleset| Rules
  Checks -->|audit only| Rules
```

The connector review crosses into the review host as data fetched from GitHub. The owner signature crosses from the admin user. The agent does not hold either signing key, the App key, or the admin browser profile.
