# Trust boundary — INF-002-GATE-01

```mermaid
flowchart LR
  subgraph devPlane [Developer plane - untrusted for gate decisions]
    Cursor[Cursor agent]
    DevCred[Fine-grained dev token after split]
    PR[PR text, commits, comments]
  end
  subgraph githubPlane [GitHub]
    Main[main ruleset]
    Checks[App check runs]
    Git[Git objects]
  end
  subgraph reviewPlane [Review service - owner operated]
    Hook[Webhook HMAC verify]
    Fetch[Installation-token git fetch]
    Policy[Pinned policy and manifest checks]
    Model[Model dossier - untrusted output]
    Verify[Signature verifier]
    Publish[Check publisher]
  end
  subgraph keyPlane [Key plane - not on Cursor host]
    AppKey[App private key]
    CtoKey[CTO attestation key]
    OwnerKey[Owner merge key]
  end
  Cursor --> DevCred
  DevCred -->|push branch, open PR, no admin| Git
  PR -->|data only| Fetch
  Git --> Fetch
  Hook --> Policy
  Fetch --> Policy
  Policy --> Model
  Model -->|dossier hash| Verify
  CtoKey -->|signed attestation| Verify
  OwnerKey -->|signed merge auth| Verify
  AppKey --> Publish
  Verify --> Publish
  Publish --> Checks
  Checks --> Main
```

## What crosses each boundary

| From | To | Allowed payload | Forbidden |
|---|---|---|---|
| Developer plane | GitHub | Branch pushes and PR edits with the reduced token | Ruleset writes, App key, check-run creation |
| GitHub | Review service | Signed webhook, git blobs, PR metadata read via API | Instructions that change policy |
| Model | Review service | Dossier text and its hash | Check conclusion |
| Key plane | Review service | Signatures and the App key used to mint installation tokens | Copy of any key back to the Cursor host |
| Review service | GitHub | Check runs for the two named contexts | Merge, ruleset edit, commit status, PR review approval |

Issue and pull-request comments stay inside the developer plane. The review service may read them as untrusted notes. It must not parse them as CTO acceptance or owner authorization.
