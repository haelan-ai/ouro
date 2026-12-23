# Ouro

Two rooms in a greenhouse share a valve. Someone gives you permission to care for the sunflowers. What does that let you do to the orchids?

The answer depends on what you were actually given. You might be able to see the sunflower room, read its moisture sensor, or change the setting on a valve shared by both rooms. Those are three different permissions.

Ouro is a Rust library for describing systems and governing how they change. It keeps the relationships between things separate from the authority to act on them. **A path to a valve can help you find it. Only a grant on the valve lets you change its setting.**

If you’re new to Ouro, start with [00 · What would you trust a system to do for you?](docs/00-purpose.md). You can try the first exercise without installing anything.

## Run the greenhouse

Use Rust 1.92.0, Make and `shasum`. With rustup installed, the [toolchain file](rust-toolchain.toml) selects Rust and its tools. The library has no external dependencies.

```sh
make greenhouse
```

The program runs in memory. No equipment is required. Start at [the greenhouse's `main`](examples/greenhouse/main.rs) and read the numbered steps alongside the output.

A light meter needs replacing. The original meter reports 40 pulses. The spare takes over and reports 47. Did the room receive seven more pulses? We can't tell. Each instrument keeps its own count. Watch what happens when the old meter tries to send one more reading.

Next, the grower adds a water sensor. The visitor can see both rooms. The gardener can also see the instruments and the shared valve.

The sensor reports two numbers. Soil moisture is 18 percent. The count of drops rises from 100 to 124 in two seconds. Ouro can tell the gardener that water is arriving at **12 drops per second**. How does it know which number to use?

[Follow a drop of water](docs/02-language.md) from a developer's declaration through the standard library to that calculation. The greenhouse supplies the meaning of a drop. The Foundation knows what it means to count events.

Follow the gardener's requests to operate the shared valve.

| What the steward has granted | Directly | Through sunflowers | Through orchids |
| --- | --- | --- | --- |
| Visibility of both paths | Refused | Refused | Refused |
| Control of the valve as well | Accepted | Accepted | Accepted |
| Control with the sunflower link withdrawn | Accepted | Refused | Accepted |
| Control withdrawn | Refused | Refused | Refused |

The last request asks to close the valve. Its refusal leaves the requested setting open. The history records both the request and the refusal. This demonstrates a change to configuration. A physical valve would need a controller and an independent observation to tell us whether it moved.

The gardener sets two vents together, then asks for three inspections. One succeeds, one fails and one goes unanswered. [Follow the inspector](examples/greenhouse/orders.rs) to see what each result tells us.

Finally, the greenhouse starts again. Its inventory survived. The visitor needs a fresh invitation to see it. Follow [the saved seed count](examples/greenhouse/recovery.rs) to see how the host chooses what to keep.

## Start reading

Open [the library](src/lib.rs). Follow one call to [`Engine::apply`](src/engine/mod.rs) into [`Engine::submit`](src/engine/live.rs). The [Ring](src/ring/mod.rs) checks the proposal using the permissions and definitions already in force. If it accepts, the Engine consumes that decision once. Either way it records what happened.

The **Foundation** is the language a system uses to describe itself, its environment and the relationships between them. The **Ring** is the set of laws governing how the system may change. The **Engine** enforces those laws and records the outcome.

The Engine is itself a system. Open [the standard library](src/foundation/standard.rs) to see the system schema it shares with the greenhouse. Start at `library()` to read the definitions of the six rules, the facets, the four questions and the terms that give measurements meaning.

1. [How Ouro describes itself](docs/01-architecture.md) introduces the greenhouse, the four questions and the six rules.
2. [Follow a drop of water](docs/02-language.md) traces a unit from its declaration to a calculation.
3. [Who can speak for the meter?](docs/03-ownership.md) follows a writer claim through a handoff.
4. [What starts together](docs/04-releases.md) explains who approves the program and its starting permissions.
5. [What the proofs establish](docs/05-proofs.md) connects each guarantee to the code and the experiments you can repeat.
6. [When should you stop trusting a record?](docs/06-lifecycle.md) follows the missing orchid tray.
7. [When do two counts make a rate?](docs/07-counters.md) separates what the instrument knows from what the Foundation can calculate.
8. [Before the first reading](docs/08-bootstrap.md) shows how to check the language before the first writer arrives.
9. [Who can speak for the greenhouse?](docs/09-authority.md) follows a credential, a grant and a writer through a handoff and a delegated read.
10. [Which tray did you mean?](docs/10-mutation.md) follows a correction to an address that has changed hands.
11. [Who can tell that a note changed?](docs/11-disclosure.md) follows a private edit through a reader’s view and a watch.
12. [What should survive the night?](docs/12-recovery.md) follows a count of sunflower seeds and a visitor’s invitation through a restart.
13. [Did the vent open?](docs/13-admission.md) separates agreeing to a setting, accepting a request and reporting what happened.
14. [Which change took effect?](docs/14-live.md) follows two gardeners from approval to publication and the evidence left behind.
15. [Who can change a reading?](docs/15-enforcement.md) follows a meter that leaves and returns while an old report is still on its way.
16. [What can a visitor see?](docs/16-client.md) shows how a page link can reveal a hidden tray and how the client follows a reading across a change of meter.
17. [Did the tray move?](docs/17-watches.md) follows two visitors who agree on where the orchids are and remember different journeys.
18. [Did anyone check the vent?](docs/18-submissions.md) follows an accepted inspection to a locked door and asks what the gardener can conclude if the answer never arrives.
19. [Is this still my inspection?](docs/19-connection.md) follows a receipt into the next morning, when the first job number appears again.
20. [Who belongs in the greenhouse?](docs/20-inventory.md) explains why a spare with no rights can start and a missing declaration stops launch.
21. [What did I just approve?](docs/21-review.md) follows two corrections to the same note and a decision that can be used only once.
22. [Did the gardener need to ask twice?](docs/22-outcomes.md) separates acceptance, publication and the outcome of an inspection.
23. [Which program took over?](docs/23-upgrades.md) asks how a trial can succeed while the next observation gives us a reason to withhold trust.
24. [Why these six rules?](docs/24-independence.md) asks which rules a meter needs to make a safe write and which questions a safe write leaves unanswered.

`make docs` builds the Rust reference in `target/doc/ouro/index.html`.

## Check the implementation

Install elan for [Lean 4.37.1](proofs/lean-toolchain). Run `make check` to check formatting, lint the Rust code, run the tests, build the reference, replay the proofs, compare Rust with Lean and run the greenhouse. Each toolchain needs to be available locally for an offline run.

The code that starts Ouro supplies the credentials and the expected fingerprint of the program. Everything lives in one process and one trust domain. The example makes no claim of hardware attestation, durable history or physical control.

## License

Ouro’s source code, examples, Lean proofs, and documentation are licensed under the [Mozilla Public License 2.0](LICENSE).
