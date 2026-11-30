import { describe, expect, it } from "vitest"
import { starRating, stars } from "./dom"

describe("starRating", () => {
  it.each([
    { earned: 0, quiet: "☆☆☆" },
    { earned: 2, quiet: "☆" },
    { earned: 3, quiet: "" },
  ])("sets apart the stars not earned yet, with $earned earned", ({ earned, quiet }) => {
    const rating = starRating(earned)

    expect(rating.textContent).toBe(stars(earned))
    expect(rating.querySelector(".stars-unearned")?.textContent).toBe(quiet)
  })

  it("is hidden from screen readers, which get the count in words from the caller", () => {
    expect(starRating(1).getAttribute("aria-hidden")).toBe("true")
  })
})
