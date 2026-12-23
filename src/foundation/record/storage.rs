// SPDX-License-Identifier: MPL-2.0

//! A store can keep an explicit partition beside an address. Check the two
//! together before discarding that extra information. A version and cleanup
//! obligations describe storage, independently of what the fields mean.
use super::{Address, Record, names};
use std::fmt;

/// Where a record lives: namespace, type and ID.
#[derive(Clone, Debug, Default, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct ScopedAddress {
    /// The partition named by the sender.
    pub namespace: String,
    /// The record's type, such as `garden.Valve.v1.configuration`. Rust spells
    /// the word `r#type`, because `type` is also a keyword.
    pub r#type: String,
    /// One instance in this collection.
    pub id: String,
}

impl ScopedAddress {
    /// Capture what a sender supplied before checking the partition.
    pub fn new(namespace: &str, r#type: &str, id: &str) -> Self {
        Self {
            namespace: namespace.to_owned(),
            r#type: r#type.to_owned(),
            id: id.to_owned(),
        }
    }

    /// The namespace and type this key is in.
    pub fn collection(&self) -> Collection {
        Collection::new(&self.namespace, &self.r#type)
    }

    /// Test both parts of the collection. No prefix matching is allowed.
    pub fn is_in(&self, collection: &Collection) -> bool {
        self.namespace == collection.namespace && self.r#type == collection.r#type
    }
}

/// The records in one namespace of one type: what a watch follows, and
/// what a writer claims.
#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct Collection {
    /// The partition named by the sender.
    pub namespace: String,
    /// The type, including its namespace.
    pub r#type: String,
}

impl Collection {
    /// Describe a collection without assigning a writer.
    pub fn new(namespace: &str, r#type: &str) -> Self {
        Self {
            namespace: namespace.to_owned(),
            r#type: r#type.to_owned(),
        }
    }
}

impl fmt::Display for Collection {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}/{}", self.namespace, self.r#type)
    }
}

impl fmt::Display for ScopedAddress {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{}/{}/{}", self.namespace, self.r#type, self.id)
    }
}

/// One record, as it stood at one version.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Stored<Body, Phase> {
    /// Partition and record identity at the storage boundary.
    pub key: ScopedAddress,
    /// Starts at one. Each new revision advances the number at this address,
    /// including a replacement after removal within one running table.
    pub version: u64,
    /// The system's chosen representation of the fields.
    pub spec: Body,
    /// Lifetime information attached to this version.
    pub phase: Phase,
    /// Who still needs the record, in name order. While any remain, a
    /// delete only moves it to cleanup.
    pub finalizers: Vec<String>,
}

impl Collection {
    /// A partition must identify the entire namespace. An empty type is
    /// the namespace itself and cannot name an individual record.
    pub fn matches_namespace(&self) -> bool {
        self.r#type.is_empty()
            || (self.r#type.starts_with(&format!("{}.", self.namespace))
                && names::namespace(&self.r#type) == self.namespace)
    }
}

impl ScopedAddress {
    /// Recover a record address while refusing a mismatched partition.
    pub fn address(&self) -> Option<Address> {
        if !self.collection().matches_namespace() || self.r#type.is_empty() {
            return None;
        }
        Some(Address::new(&self.r#type, &self.id))
    }
}

impl<Body, Phase> Stored<Body, Phase> {
    /// Borrow the contents without exposing the store's mutable metadata.
    pub fn record(&self) -> Option<Record<&Body>> {
        Some(Record {
            address: self.key.address()?,
            fields: &self.spec,
        })
    }
}
