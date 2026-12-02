pragma Singleton
import QtQuick

// Design tokens for the Quickshell island.
//
// Everything the health panel draws — every size, every colour, every weight —
// is defined here. No other file is allowed to contain a pixel, a hex literal
// or a font size of its own: the panel is generated from these tokens, so the
// grid, the type scale and the palette cannot drift apart.
//
// The compact health panel is built on a 36px unit grid:
//   * a card that spans n units is n * unit + (n - 1) * gutter tall
//   * every column is exactly `columnUnits` units tall, so all three columns
//     end on the same line by construction
//   * the window is bodyWidth + 2 * panelPadding + 2 * panelEarRadius wide
//     and columnHeight + 2 * panelPadding tall
QtObject {
  id: root

  // ===========================================================================
  // Palette — Dracula, flat and opaque
  // ===========================================================================

  property color background: "#282a36"
  property color foreground: "#f8f8f2"

  // Purple marks an active/selected state and fills sliders;
  // green/yellow/orange/red mark a threshold or a warning. The one exception is
  // the battery charge limit, which is yellow in its selected state: it is a
  // battery-health setting, not a generic toggle, and yellow is the palette's
  // "this is a deliberate limit" signal.
  property color accent: "#bd93f9"
  property color green: "#50fa7b"
  property color yellow: "#f1fa8c"
  property color orange: "#ffb86c"
  // Dracula's red is #ff5555, which measures 3.91:1 on a card and 4.28:1 on the
  // charge-limit tint: too low for text. Lifted one step so every place red is
  // printed — weather city, critical values — clears 4.5:1.
  property color red: "#ff7a7a"
  readonly property color weatherCity: root.red
  readonly property color chargeLimitActive: root.yellow

  // One muted lavender for every card label in the health panel.
  // Contrast against cardFill: 4.98:1 (WCAG AA needs 4.5:1).
  readonly property color label: "#a49bee"

  // Dimmed text (unavailable values, idle states, days outside the shown
  // month). One step darker than the label lavender, but held at the WCAG AA
  // floor rather than below it: 4.54:1 on cardFill, 5.26:1 on background.
  // Only values that are absent or inactive use it — never information the
  // reader needs right now.
  readonly property color comment: "#9d97cf"

  // Slider track / inactive chip fill.
  property color selection: "#44475a"

  // Opaque card surface: one flat colour plus a low contrast 1px border.
  readonly property color cardFill: "#313445"
  readonly property color cardBorderColor: "#3d4258"
  readonly property color cardHoverFill: "#3a3e52"
  readonly property color activeTint: "#383548"
  // Dark olive that reads as "yellow selected" behind the yellow text; yellow
  // measures 10.1:1 on it and the label lavender 4.56:1, so both clear AA.
  readonly property color chargeLimitActiveTint: "#3f3b26"
  readonly property color transparent: "transparent"

  // ===========================================================================
  // Grid — the compact panel is laid out on a 36px unit
  // ===========================================================================

  readonly property int gridUnit: 36
  readonly property int gridGutter: 8

  // Inset of the content inside the panel body, on all four sides.
  readonly property int panelPadding: 12

  // Card insets. Three variants, all declared here so no card invents one:
  //   standard — 10px on both axes
  //   dense    — 4px / 3px, for cards whose content is taller than one unit
  //   flush    — 10px / 0px, for one-unit cards that stack two text lines
  readonly property int cardPadX: 10
  readonly property int cardPadY: 10
  readonly property int cardPadXDense: 4
  readonly property int cardPadYDense: 3
  readonly property int cardPadXFlush: 10
  readonly property int cardPadYFlush: 0

  readonly property int cardRadius: 10
  readonly property int cardBorderWidth: 1

  // Spacing steps. The grid gutter (8px) is the default rhythm; these are
  // the smaller and larger steps used inside a card.
  readonly property int gapTight: 4
  readonly property int gapSmall: 6
  readonly property int gapMedium: 10
  readonly property int gapWide: 14

  // Column widths and the unit count that every column must reach.
  readonly property int columnLeftWidth: 196
  readonly property int columnMiddleWidth: 232
  readonly property int columnRightWidth: 196
  readonly property int columnUnits: 11

  // Derived body geometry: 196 + 232 + 196 + two 8px gutters = 640px of
  // columns, and 11 units + 10 gutters = 476px of height.
  readonly property int bodyWidth: columnLeftWidth + columnMiddleWidth
    + columnRightWidth + gridGutter * 2
  readonly property int columnHeight: columnUnits * gridUnit
    + (columnUnits - 1) * gridGutter
  // DropShape adds one ear radius at each side around the padded card body.
  readonly property int panelWidth: bodyWidth + panelPadding * 2 + panelEarRadius * 2
  readonly property int panelHeight: columnHeight + panelPadding * 2

  // ===========================================================================
  // Typography — one monospace family, exactly four sizes
  // ===========================================================================

  property string fontFamily: "JetBrainsMono Nerd Font"

  // caption: 10px / 600 / uppercase / 1px tracking / muted lavender
  readonly property int fontSizeCaption: 10
  readonly property int fontWeightCaption: 600
  readonly property real letterSpacingCaption: 1.0

  // body: 12px / regular / foreground
  readonly property int fontSizeBody: 12
  readonly property int fontWeightBody: 400

  // The pill clock is the one 12px string that is a landmark rather than a
  // label, so it takes body's size with a semibold weight. Monospace advances
  // do not change with weight, so the centred clock cannot move.
  readonly property int fontWeightClock: 600

  // value: 15px / 700 / foreground (or a threshold colour)
  readonly property int fontSizeValue: 15
  readonly property int fontWeightValue: 700

  // hero: 24px / 700 — the clock and the battery percentage, nothing else
  readonly property int fontSizeHero: 24
  readonly property int fontWeightHero: 700

  // Every text in the shell draws from the four steps above through the Txt
  // primitive. There is no fifth size.

  // ===========================================================================
  // Component sizes
  // ===========================================================================

  // Storage rings never scale with the card.
  readonly property int ringDiameter: 64
  readonly property int ringThickness: 5

  // Sparkline inside the CPU and GPU cards. A new sample is taken on every
  // service read (2 s), so the graph holds the last two minutes.
  readonly property int sparklineHeight: 36
  readonly property color graphLow: root.accent
  readonly property int graphSampleCount: 60
  readonly property int graphBorderWidth: 1
  readonly property int graphInset: 2
  readonly property real graphLineWidth: 1.5
  readonly property color graphGrid: "#263a3e52"

  // Calendar day rows.
  readonly property int calendarRowHeight: 24

  // Slider track.
  readonly property int sliderTrackHeight: 4
  readonly property int sliderTrackRadius: 2

  // Weather glyph and the toggle icons.
  readonly property int weatherGlyphSize: 40
  readonly property int toggleIconSize: 18
  readonly property int toggleChipPadX: 3
  readonly property real toggleIconLineWidth: 1.6
  readonly property int tooltipDelay: 500
  readonly property int hoverCollapseDelay: 180
  readonly property int healthPanelAutoCloseMs: 15000
  readonly property int notificationActionWidth: 84
  readonly property int speakerIconSize: 14
  readonly property int chevronIconSize: 12

  // Toggle chips (DND / AWAKE / BT) and the charge limit chips.
  readonly property int chipRadius: 6
  readonly property int chipPadX: 6
  readonly property int chipHeight: 26

  // --- island pill ----------------------------------------------------------
  // Screen strip the bar reserves. The pill is 32px tall and hangs off the top
  // edge; the 4px under it is the clearance from the first tiled window (one
  // gap step, so the window sits as far from the pill as it does from the side
  // walls), and a display cutout (Config.displayCutouts) pushes the whole strip
  // deeper.
  readonly property int barReservedHeight: 36
  // One 24px slot for every glyph and every hit area in the pill, and one
  // 16px glyph size: tray icons, action icons and the battery therefore sit on
  // the same optical line whether the pill is collapsed or open, and no zone
  // can invent a size of its own.
  readonly property int pillHeight: 32
  readonly property int pillSlot: 24
  readonly property int pillGlyph: 16
  // Between two slots of the same group (two tray icons, icon and value).
  readonly property int pillSlotGap: 8
  // Between two groups: 12px of air, a 1px rule, another 12px of air.
  readonly property int pillGroupGap: 12
  readonly property int pillPaddingLeft: 12
  readonly property int pillPaddingRight: 12
  // Workspace slots. One size everywhere: 22px cell, 4px pitch gap, so the
  // collapsed pill and the expanded strip cannot drift apart.
  readonly property int wsSlot: 22
  readonly property int wsGap: 4
  readonly property int wsRadius: 11
  readonly property int wsDotSize: 3
  // Slot 10 carries two digits in a 22px cell; condensing the tracking is the
  // only way both digits stay inside the pill without shrinking the type.
  readonly property real wsCondensedTracking: -0.6
  // The collapsed pill is content-driven, but a run of tray icons and a long
  // app title must not push it off the screen: it is clamped to this band and
  // the title absorbs the difference by eliding.
  readonly property int pillMinWidth: 150
  readonly property int pillMaxWidth: 760
  readonly property int pillTitleMaxWidth: 300
  readonly property int pillDividerWidth: 1

  // --- Visual polish tokens ---
  readonly property color cardHighlight: Qt.rgba(1, 1, 1, 0.05)  // 1px inner top highlight
  readonly property color cardEdgeDark: Qt.rgba(0, 0, 0, 0.12)   // 1px inner bottom edge
  readonly property color cardPressFill: Qt.rgba(0, 0, 0, 0.18)  // visibly stronger than hover
  readonly property color accentHairline: Qt.alpha(accent, 0.35)
  readonly property color ringTrail: Qt.darker(selection, 1.25)  // one step darker than selection

  readonly property int pressDuration: 80
  readonly property int pillDividerHeight: 16
  readonly property color pillDivider: "#50566b"
  readonly property int toggleBadgeSize: 12

  // Calendar: a day cell is a square highlight behind the number.
  readonly property int calendarCellSize: 20
  readonly property int calendarCellRadius: 6

  // Segmented battery bar.
  readonly property int batteryBarSegments: 10
  readonly property int batteryBarHeight: 8
  readonly property int batteryBarGap: 2
  readonly property int batteryBarRadius: 2

  // Fixed column widths inside cards.
  readonly property int procCpuColWidth: 38
  readonly property int procRamColWidth: 38
  readonly property int metricValueWidth: 40
  readonly property int compactCaptionWidth: 28
  readonly property int networkGlyphWidth: 16
  readonly property int weatherSunColWidth: 50
  readonly property int monthArrowHitSize: 16
  readonly property int pillTimeWidth: 44
  readonly property int pillDateWidth: 92
  readonly property int pillIpMaxWidth: 140
  readonly property int pillMeterMaxWidth: 80
  readonly property int chargeLimitValueWidth: 48
  readonly property int chargePopupWidth: 286
  readonly property int chargePopupRowHeight: 44
  readonly property int chargePopupGap: 8
  readonly property int chargePopupPad: 12
  // Gap between the pill and a popup card: both dialogs are horizontally
  // centred but stay near the island, so the eye does not have to travel.
  readonly property int popupTopGap: 5
  readonly property int chargeRadioSize: 14
  readonly property int chargeRadioDot: 6
  // Prayer popup: the charge-limit frame - same card, radius, padding, border -
  // with one compact row per prayer instead of a tappable option row.
  readonly property int prayerPopupWidth: root.chargePopupWidth
  readonly property int prayerPopupRowHeight: 32
  readonly property int prayerPopupTimeWidth: 44
  readonly property int fanLabelWidth: 34
  readonly property int fanHeaderHeight: 12
  readonly property int fanLineHeight: 18
  readonly property int ramBarHeight: 4

  // One control row (VOL / BRI): label slot, icon slot, value slot.
  readonly property int controlRowHeight: 22
  readonly property int controlLabelWidth: 28
  readonly property int controlIconWidth: 20
  readonly property int controlValueWidth: 34

  // Right aligned latency column in the network card ("999ms").
  readonly property int latencyColWidth: 96

  // ===========================================================================
  // Thresholds
  // ===========================================================================

  // Every band is inclusive at its lower edge: a value exactly equal to a
  // threshold takes the next colour up (except battery, which reads downward).
  readonly property int loadWarning: 40
  readonly property int loadHigh: 75
  readonly property int loadCritical: 90
  readonly property int memoryWarning: 60
  readonly property int memoryHigh: 78
  readonly property int memoryCritical: 90
  readonly property int temperatureWarning: 60
  readonly property int temperatureHigh: 75
  readonly property int temperatureCritical: 88
  readonly property int latencyWarning: 30
  readonly property int latencyHigh: 80
  readonly property int latencyCritical: 150
  readonly property int batteryLow: 15
  readonly property int batteryCritical: 10
  // A low-battery alert re-arms once the level climbs this many points above
  // its threshold, so a reading that hovers on the line does not re-alert.
  readonly property int batteryRearmMargin: 2
  // Disk bands read a little tighter than the other telemetry: a nearly full
  // filesystem is a real problem well before 90%.
  readonly property int diskWarning: 70
  readonly property int diskHigh: 85
  readonly property int diskCritical: 93

  // The same ramp, but a healthy value stays in the foreground colour: text
  // only turns into an accent when there is something to report.
  function stateColor(value, warning, high, critical) {
    if (value >= critical) return root.red
    if (value >= high) return root.orange
    if (value >= warning) return root.yellow
    return root.foreground
  }

  function loadColor(value) {
    return root.stateColor(value, root.loadWarning, root.loadHigh, root.loadCritical)
  }

  function graphColor(value) {
    return value >= root.loadWarning ? root.loadColor(value) : root.accent
  }

  function memoryColor(value) {
    return root.stateColor(value, root.memoryWarning, root.memoryHigh, root.memoryCritical)
  }

  function temperatureColor(value) {
    return root.stateColor(value, root.temperatureWarning, root.temperatureHigh, root.temperatureCritical)
  }

  function latencyColor(value) {
    if (value < 0) return root.comment
    return root.stateColor(value, root.latencyWarning, root.latencyHigh, root.latencyCritical)
  }

  function latencyLabel(value) {
    var v = Number(value)
    if (!isFinite(v) || v < 0) return "--"
    if (v < root.latencyWarning) return "SOLID"
    if (v < root.latencyHigh) return "GOOD"
    return "FAIR"
  }

  // Battery reads downward: yellow at or below 15, red at or below 10. Above
  // that it stays neutral. Being plugged in does not mask the low levels — a
  // phone on a weak charger at 8% is still an alarm — it only turns the healthy
  // level green.
  function batteryColor(value, charging) {
    if (value <= root.batteryCritical) return root.red
    if (value <= root.batteryLow) return root.yellow
    return charging ? root.green : root.foreground
  }

  function diskColor(value) {
    if (value < 0) return root.comment
    // green < 70, yellow 70-85, orange 85-93, red >= 93
    if (value >= root.diskCritical) return root.red
    if (value >= root.diskHigh) return root.orange
    if (value >= root.diskWarning) return root.yellow
    return root.green
  }

  // Storage meters read green when healthy: a ring is a status instrument, so
  // "nothing to report" is itself information, unlike the numeric text values
  // above which stay foreground until they cross a band. The ring, its label
  // and its numbers all read from this one function so a cell can never
  // disagree with itself.
  function storageColor(value) {
    if (value < 0) return root.comment
    return root.diskColor(value)
  }

  // Which filesystems the storage card shows is a personal setting, not a
  // design token: see Config.diskMounts.

  // ===========================================================================
  // Motion and shape
  // ===========================================================================

  property int animDurationFast: 150
  property int animDurationNormal: 250
  property int animDurationSlow: 350

  // Drop shapes. Both the island pill and the health panel use the same
  // DropShape component, so their silhouette is identical by construction;
  // only the radii differ. Top corners are concave (inverted) so the surface
  // reads as hanging from the top screen edge; bottom corners are convex.
  property int panelEarRadius: 26
  property int panelBottomRadius: 26
  property int pillEarRadius: 14
  property int pillBottomRadius: 14

  property int panelDropInDuration: 280
  property int panelDropOutDuration: 180

  // A ShapePath stroke takes a single colour, so the old cyan->purple gradient
  // is expressed as one low-alpha blend of the two ends of that ramp.
  readonly property color shapeBorder: Qt.rgba(0.64, 0.75, 0.985, 0.30)

  // Border for the clear pill surface, where the stroke is the only thing
  // holding the silhouette against the wallpaper instead of a fill. Same hue,
  // roughly double the alpha; the panel keeps `shapeBorder` because it always
  // has its own fill behind the stroke.
  readonly property color shapeBorderClear: Qt.rgba(0.64, 0.75, 0.985, 0.55)
}
