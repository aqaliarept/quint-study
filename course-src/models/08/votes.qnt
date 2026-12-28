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
//S
    ballot: Voters.mapBy(_ => 0),
//T
//~    ballot: Map(), // TODO: Map() is an empty map; replace it
//E
    open: true,
  }

  // 8.1: true if voter v has voted.
  def hasVoted(v) =
//S
    s.ballot.get(v) != 0
//T
//~    false // TODO
//E

  // 8.1: while the vote is open, a voter who has not voted yet chooses option o.
  action castVote(v, o) = all {
//S
    s.open,
    not(hasVoted(v)),
    s' = {
      ...s,
      ballot: s.ballot.set(v, o),
    },
//T
//~    false, // TODO guard
//~    s' = s, // TODO update
//E
  }

  // 8.2: the vote closes only when every voter has voted.
  action close = all {
//S
    s.open,
    Voters.forall(v => hasVoted(v)),
//T
//~    s.open, // TODO: and every voter has voted
//E
    s' = {
      ...s,
      open: false,
    },
  }

  // 8.3: a new vote: every ballot back to 0, and open again.
  def fresh =
//S
    { ballot: Voters.mapBy(_ => 0), open: true }
//T
//~    s // TODO
//E

  // 8.3: a closed vote can be reopened as a fresh vote.
  action reopen = all {
//S
    not(s.open),
    s' = fresh,
//T
//~    false, // TODO guard
//~    s' = s, // TODO: use fresh
//E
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
//S
  observation unanimous = Options.exists(o => Voters.forall(v => s.ballot.get(v) == o))
//T
//~  observation unanimous = false // TODO
//E
}
