// @vitest-environment node
import { describe, expect, it } from "vitest"
import { renderSiteNav } from "./site-nav"

describe("site nav", () => {
  it("links every page under the site's base", () => {
    const nav = renderSiteNav("/nvimble/", "")
    expect(nav).toContain(`<a href="/nvimble/#daily">Daily</a>`)
    expect(nav).toContain(`<a href="/nvimble/boards/">Leaderboards</a>`)
    expect(nav).toContain(`<a class="site-nav-home" href="/nvimble/">nvimble</a>`)
  })

  it("marks the page it's on, and only that one", () => {
    const nav = renderSiteNav("/", "boards/")
    expect(nav).toContain(`<a href="/boards/" aria-current="page">Leaderboards</a>`)
    expect(nav.match(/aria-current/g)).toHaveLength(1)
  })
})
