// SPDX-License-Identifier: MPL-2.0

//! Two copies of one greenhouse program have different responsibilities.
//! A person wants the next shift to observe the valve. What if a different
//! shift starts before we can check who actually took over?

use ouro::{
    Address, Release, Right, VerifiedImage,
    engine::upgrade::{Expected, Selection, Trial},
};

pub fn handoff(program: &VerifiedImage, base: &str) {
    // 1. Use the very same measured executable twice. Change just the
    // permission that comes with it. Each complete plan has its own digest.
    let valve = Address::new(super::VALVE, "shared");
    let fingerprint = |right| {
        let plan = Release::default().participant("attendant", [right]);
        plan.measure(program)
            .iter()
            .map(|b| format!("{b:02x}"))
            .collect::<String>()
    };
    let watch = fingerprint(Right::See(valve.clone()));
    let operate = fingerprint(Right::Operate(valve));
    assert_ne!(watch, operate);

    // 2. The names below stand for evidence supplied by the greenhouse.
    // We simulate two independent trials to see both possible endings.
    let site = "east greenhouse";
    let trial = |delivery, request| {
        let report = Selection::new(base, &watch, delivery, "spare controller").unwrap();
        let staged = Expected::new(site, base, &watch)
            .staged(delivery, report.clone())
            .unwrap();
        staged
            .admit(request)
            .finish(&site, &request, &report, Trial::Committed)
            .unwrap()
    };
    // 3. Someone started the operating plan after our first trial. A
    // truthful observation of that plan cannot confirm the observer.
    assert!(trial("morning", 1).confirm(&site, &operate).is_none());
    // 4. This time the observer is still in place. Only this plan can
    // become our expectation for the next visit.
    let confirmed = trial("afternoon", 2).confirm(&site, &watch).unwrap();
    assert_eq!(confirmed.measurement(), watch);
    println!(
        "\nGreenhouse handoff\n  Same program, different grants. Only the observer's plan matched the approved trial."
    );
}
