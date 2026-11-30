export type Child = Node | string | null | undefined | false

export type ElementProps = {
  readonly className?: string
  readonly attrs?: Readonly<Record<string, string>>
}

/** Minimal element builder: `h("p", { className: "x" }, ["text", child])`. */
export function h<K extends keyof HTMLElementTagNameMap>(
  tag: K,
  props: ElementProps = {},
  children: readonly Child[] = [],
): HTMLElementTagNameMap[K] {
  const element = document.createElement(tag)
  if (props.className !== undefined) {
    element.className = props.className
  }
  for (const [name, value] of Object.entries(props.attrs ?? {})) {
    element.setAttribute(name, value)
  }
  for (const child of children) {
    if (child !== null && child !== undefined && child !== false) {
      element.append(child)
    }
  }
  return element
}

const MAX_STARS = 3

export function stars(count: number): string {
  return "★".repeat(count) + "☆".repeat(MAX_STARS - count)
}

/**
 * A level's best stars as a decoration beside its title; the caller says the same in
 * words for screen readers. The stars not yet earned get their own element, so a list
 * of unplayed levels can draw them quietly instead of as a column of colour.
 */
export function starRating(count: number): HTMLElement {
  return h("span", { className: "stars", attrs: { "aria-hidden": "true" } }, [
    h("span", {}, ["★".repeat(count)]),
    h("span", { className: "stars-unearned" }, ["☆".repeat(MAX_STARS - count)]),
  ])
}
