# Map Integrations

Read when adding map components, location UIs, or any geospatial visualization.

## React default: MapCN
**URL:** https://www.mapcn.dev/

Preferred map solution for React TDvorak projects. Clean embeddable components, no API key friction for basic usage, lightweight integration. Do not pull MapCN into SolidJS or non-React projects (never mix React into SolidJS).

## When to Use
Store/branch locators, contact page maps, route/directions UI, any location-based component.

## React Integration
1. Visit https://www.mapcn.dev/ to generate embed or component code.
2. Wrap output in a project-styled container (consistent with `references/ui-standards.md`).
3. Keep map UI calm and minimal — no unnecessary controls or branding clutter.

## SolidJS / non-React & React fallbacks
For SolidJS or non-React projects, or when MapCN cannot serve a React use case:
- **MapLibre GL** — vector tile rendering, heavy interactivity, custom layers, offline tiles, advanced geospatial processing (use directly in SolidJS).
- **Leaflet** + OpenStreetMap tiles — lightweight custom interactive maps without React.

Prefer MapCN first in React projects; use MapLibre GL or Leaflet directly in SolidJS.
