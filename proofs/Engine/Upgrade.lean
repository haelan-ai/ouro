-- SPDX-License-Identifier: MPL-2.0

import Engine.Release
import Client.Connection
import Client.Review

/- A signed program may have more than one approved composition. In a
greenhouse the same program can come with permission to read a gauge or
to operate a pump. A successful trial of the former cannot justify
trusting the latter.

Names stand for authenticated identities. The host checks signatures,
rechecks the stored contents, associates a result with the admission
that caused it, and verifies the freshness of a quote. We model which
of those observations may be joined, including across a restart. -/
namespace Upgrade
open Connection (Peer Work)

structure Composition where
  base : Nat
  measurement : Nat
  deriving DecidableEq

structure Selection where
  composition : Composition
  transfer : Nat
  slot : Nat
  deriving DecidableEq

structure Admission where
  peer : Peer
  work : Work
  selected : Selection
  deriving DecidableEq

inductive Trial where
  | committed | rolledBack | incomplete
  deriving DecidableEq

structure Quote where
  peer : Peer
  measurement : Nat
  deriving DecidableEq

/-- A release approval names the complete composition. A transfer
    acknowledgment also identifies the occurrence of this upload. -/
def stage (approved : Composition) (transfer : Nat) (report : Selection) : Option Selection :=
  if report.composition = approved ∧ report.transfer = transfer then some report else none

/-- The Engine may have restarted. The issuing installation and the
    particular admission must still be recognizable in its answer. -/
def finish (asked reported : Admission) (trial : Trial) : Option Admission :=
  if trial = .committed ∧ asked = reported then some asked else none

def confirm (done : Admission) (quote : Option Quote) : Option Nat :=
  let expected := done.selected.composition.measurement
  if quote = some ⟨done.peer, expected⟩ then some expected else none

def authorize (approved : Composition) (transfer : Nat) (asked reported : Admission)
    (trial : Trial) (quote : Option Quote) : Option Nat := do
  let selected ← stage approved transfer asked.selected
  let done ← finish { asked with selected } reported trial
  confirm done quote

/-- This is an equivalence. It also rules out accidentally refusing the
    exact positive history. An absent or unverified quote is represented
    by none. -/
theorem exactHistory (approved : Composition) (transfer : Nat) (a r : Admission)
    (t : Trial) (q : Option Quote) (measurement : Nat) :
    authorize approved transfer a r t q = some measurement ↔
      a.selected.composition = approved ∧ a.selected.transfer = transfer ∧
      t = .committed ∧ a = r ∧ q = some ⟨a.peer, approved.measurement⟩ ∧
      measurement = approved.measurement := by
  by_cases hs : a.selected.composition = approved ∧ a.selected.transfer = transfer
  · rcases hs with ⟨he, ht⟩
    by_cases hc : t = .committed ∧ a = r
    · rcases hc with ⟨rfl, rfl⟩
      simp [authorize, stage, finish, confirm, he, ht, eq_comm]
    · simp [authorize, stage, finish, he, ht, hc]
      exact fun h₁ h₂ => False.elim (hc ⟨h₁,h₂⟩)
  · simp [authorize, stage, hs]
    exact fun h₁ h₂ => False.elim (hs ⟨h₁,h₂⟩)

/-- An observation counts only while this particular admission remains
    healthy and its evidence can be recorded. The host supplies a monotonic
    clock and a new signature check at the end of the interval. -/
def observe (previous : Option (Admission × Nat)) (current : Admission)
    (now interval : Nat) (healthy reverified : Bool) : Option (Admission × Nat) × Bool :=
  if healthy then
    match previous with
    | none => (some (current, now), false)
    | some (prior, start) =>
      if prior ≠ current then (some (current, now), false)
      else if start + interval ≤ now then (none, reverified)
      else (previous, false)
  else (none, false)

theorem noInheritedTime (old current : Admission) (start now interval : Nat)
    (healthy reverified : Bool) (changed : old ≠ current) :
    (observe (some (old,start)) current now interval healthy reverified).2 = false := by
  cases healthy <;> simp [observe, changed]

theorem settled (previous : Option (Admission × Nat)) (current : Admission)
    (now interval : Nat) (healthy reverified : Bool) :
    (observe previous current now interval healthy reverified).2 = true ↔
      healthy = true ∧ reverified = true ∧
      ∃ start, previous = some (current,start) ∧ start + interval ≤ now := by
  cases previous with
  | none => cases healthy <;> simp [observe]
  | some pair =>
    obtain ⟨old,start⟩ := pair
    by_cases same : old = current
    · subst old
      by_cases ready : start + interval ≤ now <;> cases healthy <;> simp [observe, ready]
    · cases healthy <;> simp [observe, same]

/-- The previous file is replaced only if the trust basis is still current.
    A concurrent operator's decision is never reverted to an older value. -/
def save (current : Nat) (unchanged : Bool) (decision : Option Nat) : Nat :=
  if unchanged then decision.getD current else current

theorem replacementRequiresEvidence {current : Nat} {unchanged : Bool} {decision : Option Nat}
    (changed : save current unchanged decision ≠ current) :
    unchanged = true ∧ decision = some (save current unchanged decision) := by
  cases unchanged <;> cases decision <;> simp_all [save]

theorem rollbackKeepsPin (current : Nat) (unchanged : Bool) (approved : Composition)
    (transfer : Nat) (a r : Admission) (q : Option Quote) :
    save current unchanged (authorize approved transfer a r .rolledBack q) = current := by
  have refused : authorize approved transfer a r .rolledBack q = none := by
    cases h : authorize approved transfer a r .rolledBack q with
    | none => rfl
    | some n => exact False.elim (by have bad := (exactHistory _ _ _ _ _ _ _).mp h; simp at bad)
  simp [refused, save]

/-- Even if both selections are legitimate, a base comparison loses the
    difference between them. This is an explicit counterexample. -/
theorem sameBaseIsInsufficient :
    ∃ first second : Composition, first.base = second.base ∧
      first.measurement ≠ second.measurement ∧ stage first 3 ⟨second,3,1⟩ = none :=
  ⟨⟨1,7⟩, ⟨1,8⟩, by decide⟩

/-- The review names an organization, the anchors it saw, and one
    immutable composition. A successful history starting at this review
    ends at that same composition even if another lawful release has the
    same base. The host checks that the preview faithfully renders the
    bytes and that signatures bind the identities in this model. -/
def document (c : Composition) : Review.Document := .setting c.base c.measurement

theorem reviewedThroughBoot {organization anchors destination current transfer m : Nat}
    {permitted : Bool} {reviewed signed : Composition} {a r : Admission} {t : Trial} {q : Option Quote}
    (issued : Review.submit ⟨organization, anchors, [document reviewed]⟩
      destination current permitted = some [document signed])
    (kept : authorize signed transfer a r t q = some m) :
    organization = destination ∧ anchors = current ∧ permitted = true ∧
      signed = reviewed ∧ r.selected.composition = reviewed ∧
      r.work = a.work ∧ q = some ⟨a.peer, reviewed.measurement⟩ ∧ m = reviewed.measurement := by
  obtain ⟨ho, ha, hp, hd⟩ := (Review.exactSubmission _ _ _ _ _).mp issued
  have same : signed = reviewed := by
    cases signed
    cases reviewed
    simp [document] at hd
    simp [hd]
  obtain ⟨hc, _, _, hr, hq, hm⟩ := (exactHistory _ _ _ _ _ _ _).mp kept
  subst signed
  subst r
  exact ⟨ho, ha, hp, rfl, hc, rfl, hq, hm⟩

/-- A later quote does not relax the requirements on the release itself. -/
theorem checkedLaunch {policy : Library.Policy} {base : Definitions.Catalog}
    {plan : Release.Plan} {steward : Nat} {valid : Definitions.Catalog → Bool}
    {boot : Release.Boot} {approved : Composition} {transfer : Nat}
    {a r : Admission} {t : Trial} {q : Option Quote} {m : Nat}
    (ok : Release.launch policy base plan steward (authorize approved transfer a r t q).isSome valid = some boot)
    (observed : q = some ⟨a.peer,m⟩) :
    m = approved.measurement ∧ valid boot.catalog = true ∧
      Release.enroll steward [] plan.participants = some boot.grants := by
  obtain ⟨checked, hv, _, hg⟩ := Release.checked ok
  cases h : authorize approved transfer a r t q with
  | none => simp [h] at checked
  | some n =>
    obtain ⟨_, _, _, _, hq, _⟩ := (exactHistory _ _ _ _ _ _ _).mp h
    rw [observed] at hq
    exact ⟨by simpa using hq, hv, hg⟩
end Upgrade
