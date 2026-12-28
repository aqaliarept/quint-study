// Exercises 8.1 to 8.3: maps, definitions and quantifiers.
// Three voters choose between two options, then the vote closes.
// Run: ./check 8.1, ./check 8.2, then ./check 8.3
module votes {
  pure val Voters = Set(1, 2, 3)
  pure val Options = Set(1, 2)

  type State = {
    ballot: int -> int,   // voter -> chosen option, 0 = has not voted yet
    open: bool,           // the vote still accepts ballots
  }
  var s: State

  // 8.1: every voter starts at 0 (use mapBy), and the vote is open.
  action init = s' = {
    ballot: Voters.mapBy(_ => 0),
    open: true,
  }

  // 8.1: true if voter v has voted.
  def hasVoted(v) =
    s.ballot.get(v) != 0

  // 8.1: while the vote is open, a voter who has not voted yet chooses option o.
  action castVote(v, o) = all {
    s.open,
    not(hasVoted(v)),
    s' = {
      ...s,
      ballot: s.ballot.set(v, o),
    },
  }

  // 8.2: the vote closes only when every voter has voted.
  action close = all {
    s.open,
    Voters.forall(v => hasVoted(v)),
    s' = {
      ...s,
      open: false,
    },
  }

  // 8.3: a new vote: every ballot back to 0, and open again.
  def fresh =
    { ballot: Voters.mapBy(_ => 0), open: true }

  // 8.3: a closed vote can be reopened as a fresh vote.
  action reopen = all {
    not(s.open),
    s' = fresh,
  }

  action step = any {
    { nondet v = Voters.oneOf() nondet o = Options.oneOf() castVote(v, o) },
    close,
    reopen,
    s' = s,
  }

  invariant validBallots = Voters.forall(v => s.ballot.get(v).in(Set(0, 1, 2)))
  invariant closedMeansAllVoted = not(s.open) implies Voters.forall(v => hasVoted(v))

  // 8.2: one option got every vote.
  observation unanimous = Options.exists(o => Voters.forall(v => s.ballot.get(v) == o))
}
