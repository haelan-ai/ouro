# Which program took over?

The greenhouse has one program for looking after the water valve. On one shift the attendant may check the valve. On another the attendant may open it.

If I tell you the program is exactly the one you approved, have I told you who can turn on the water?

We need to know what came with the program. The same instructions can run with different grants. A **composition** is the program together with the definitions, participants and rights chosen for it. The [release](../src/engine/release.rs) gives us a way to measure that whole choice. We can change one grant, leave the program alone and see the difference.

## Try it

Run `make greenhouse`. Look for **Greenhouse handoff** and open [the example](../examples/greenhouse/upgrade.rs). Both plans borrow the same measured executable. The first gives the attendant permission to see the valve. The second gives permission to operate it.

Imagine you chose the observer. The spare controller starts that plan successfully. Before you return to check on it, someone starts the operating plan. You ask the controller what it runs and get an accurate answer.

Two things are true at once. Your trial succeeded. The plan you chose is no longer running.

A **pin** is an expectation you save for the next visit. Saving the operating plan now would turn a truthful observation into approval of a change you never chose. Keep the previous pin and report both facts.

## Follow the evidence

Suppose the delivery van returns twice carrying the same equipment. The labels on the boxes tell you what arrived. A delivery receipt tells you which trip brought it. You need that distinction when the first delivery went well and the second stopped halfway.

```text
What did I choose?       base program + approved measurement
                                         │
Which delivery arrived?  transfer ────────┤
Where did it land?       location ────────┘
                                         │
                                     selection
                                         │
Who accepted the work?   installation + request
                                         │
What happened?                  matching trial result
                                  │              │
                              committed       rolled back
                                  │              │
What runs now?             fresh observation     │
                             │           │       │
                           matches    different or missing
                             │                   │
                        eligible to pin    keep existing pin
```

The [Engine](../src/engine/upgrade.rs) gives each step a different Rust type. That lets you see where the evidence comes from and where it runs out.

| Start here | What you have learned | What you can do next |
| --- | --- | --- |
| `Expected` | Which installation and composition you chose | Compare a staging report with the acknowledged delivery |
| `Staged` | The destination received that delivery at a particular location | Bind the accepted request to it |
| `Admitted` | Which request the destination accepted | Check the result against that installation, request and selection |
| `Committed` | The trial succeeded | Compare a fresh observation from that installation with the approved measurement |

Each step consumes its input. A caller cannot turn a staging report directly into a successful trial through the public API. A [review](21-review.md) can be consumed once. A separate review can approve another composition. The fact that either choice was lawful tells us nothing about which one a particular person requested.

The **Foundation** gives these records meaning. The **Ring** requires a valid grant for the change, including a change to what we trust. The **Engine** keeps the evidence for one change together. An observation can answer *what is*. Someone still has to decide *what ought to be*. A possible improvement answers *what could be*. Only authority can answer *what may be done*.

## What the host must supply

The greenhouse simulates deliveries and measurements. In a deployment, the host has to authenticate the installation, check signatures, verify that the measured bytes correspond to the running program and supply fresh evidence. It must keep the work identity unique across restarts, protect stored evidence and compare the saved trust decision again when replacing it. If the person responsible for the greenhouse changes that decision during the trial, the returning observer must leave it alone.

The portable library cannot tell whether an instrument is telling the truth. It can tell when two reports identify different work. Keeping that distinction explicit makes it possible to use the same rules with different instruments.

## What we can prove

[Lean](../proofs/Engine/Upgrade.lean) exhibits two compositions with the same base and different measurements. `exactHistory` gives necessary and sufficient conditions for a matching history. `reviewedThroughBoot` connects the original review and its unchanged authority to the final observation. `rollbackKeepsPin` and `replacementRequiresEvidence` explain what happens when the trial fails or a newer decision intervenes. `checkedLaunch` keeps the separate requirements for valid definitions and participant grants.

Suppose one plan ran well all morning. You start a different plan a moment before the inspection. How long have you seen **this** plan working? `noInheritedTime` proves that the new trial cannot count the previous trial's time. `settled` gives the conditions for finishing the wait. The host has to observe the same trial for the required interval and verify it again at the end. A failed observation clears the starting time.

Run `make compare` and compare [the Rust experiment](../examples/compare/upgrade.rs) with [the Lean cases](../proofs/Cases/Upgrade.lean). Out of 4,096 combinations, 512 have the selected delivery. Four also have the right trial. Only one has all the evidence to confirm the choice. Those counts describe the variations we chose. They say nothing about the odds of a real upgrade succeeding.

For the scope of the proof and the assumptions behind the comparison, see [What the proofs establish](05-proofs.md).
