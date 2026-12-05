# TCG Factory — Project & UI Rules

## Non-Negotiable UI Rules

1. **Zero Inline StyleBoxFlat Overrides:** Never create ad-hoc `StyleBoxFlat` instances in scene scripts. Always use `theme_type_variation` presets from `TCGFactoryTheme` (`res://ui/tcg_factory_theme.gd`) or extend `tcg_factory_theme.gd`.
2. **No Rainbow Outlines or Pill Shapes:** Keep `corner_radius` at `0–2px`. Never use different colored borders to distinguish sibling buttons or panels.
3. **Strict Palette Discipline:** Use only `TCGFactoryTheme` color constants. Reserve `COL_PRESS_ACCENT` (`#D93829`) exclusively for primary CTAs, bottleneck warnings, and the 1.000.000 m paper spool meter.
4. **No Unicode Emojis in UI Strings:** Never put emojis in `Label` or `Button` text (Godot's fallback font renders `▯` boxes). Use clean ASCII/monospace labels or `TextureRect` icons.
5. **Tabular Monospace for Numbers:** Use `MonoTelemetry` or `InkValueLarge` for all ticking counters (`m`, `m/s`, `€`, card counts) to prevent horizontal jitter.
