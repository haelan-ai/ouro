// SPDX-License-Identifier: MPL-2.0

//! Work through every combination of grants before adding a transport.
use ouro::ring::disclosure::{Difference, Disclosure};

#[test]
fn navigation_inspection_and_activity_are_independent() {
    for mask in 0_u16..128 {
        let bit = |i: u32| mask & (1 << i) != 0;
        let (see, inspect, track) = (bit(0), bit(1), bit(2));
        let (sensitive, reveal, target, follow) = (bit(3), bit(4), bit(5), bit(6));
        let access = Disclosure::new(see, inspect, track);
        assert_eq!(access.visible(), see);
        assert_eq!(access.inspects(), see && inspect);
        assert_eq!(access.tracks(), see && track);
        assert_eq!(
            access.field(sensitive, reveal),
            see && inspect && (!sensitive || reveal)
        );
        assert_eq!(
            access.membership(sensitive, reveal),
            see && (!sensitive || reveal)
        );
        assert_eq!(access.link(target, follow), see && target && follow);
    }
}

#[test]
fn every_notice_reconstructs_the_next_view_without_a_private_sequence_number() {
    let mut previous = None;
    for next in [None, Some(0), Some(0), Some(1), None, None, Some(1)] {
        let notice = Difference::between(previous.as_ref(), next);
        assert_eq!(notice.is_none(), previous == next);
        previous = match notice {
            None => previous,
            Some(Difference::Appeared(value) | Difference::Changed(value)) => Some(value),
            Some(Difference::Lost) => None,
        };
        assert_eq!(previous, next);
    }
}
