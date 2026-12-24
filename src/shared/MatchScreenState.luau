--!strict
-- What the island server and the match screen tell each other.

export type MatchAction = "LeaveMatch" | "EndMatch"

-- Sent once, when the match is over.
export type MatchResult = { won: boolean, secondsLeft: number }

-- This file only holds types, but Roblox needs every module to return something.
return {}
