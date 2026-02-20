// ============================================================================
// 2FA (Two-Factor Attribution) — Multi-Portfolio M-Code Patterns
// ============================================================================
// Three table types:
//   A) Time Series (UDH)       — subperiod rows + "Total" row
//   B) Snapshot Horizon        — single-horizon (MTD/QTD/YTD/3M/1AM)
//   C) Multi-Horizon Combined  — snapshot horizons + UDH "Total" slice
// ============================================================================


// ============================================================================
// A) 2FA – UDH (Formatted)
// ============================================================================
// Query name: 2FA - UDH (Formatted)
//
// Multi-portfolio, subperiod rows + a "Total" row.
// total0/group1 confirmed as Sector/Company Name.
// ----------------------------------------------------------------------------

let
    // --- SOURCE (EC UDH call) ---
    Source =
        v3_multi_port_udh(
            #"Universe Table",
            #"Benchmark Table",
            component_id_2FB,
            null, null, null,
            #"Delay In Seconds",
            null
        ),

    // --- CLEAN / TRANSFORM ---
    Renamed =
        Table.RenameColumns(
            Source,
            {{"total0","Sector"}, {"group1","Company Name"}},
            MissingField.Ignore
        ),

    // Ensure Symbol exists (template pattern)
    WithSymbol =
        add_symbol(Renamed, "Symbol", "group3"),

    // Canonical ID: prefer Symbol, fallback to Ticker
    WithID =
        Table.AddColumn(
            WithSymbol,
            "ID",
            each
                let
                    s = Record.FieldOrDefault(_, "Symbol", null),
                    t = Record.FieldOrDefault(_, "Ticker", null)
                in
                    if s <> null and Text.Trim(Text.From(s)) <> ""
                    then Text.From(s)
                    else if t <> null then Text.From(t)
                    else null,
            type text
        ),

    // Unpivot FactSet " | " metric columns (template function)
    Unpivoted =
        unpivot_columns(WithID, {"Date Range","VS","Args"}, true),

    // Harden pivot key (common null->text issue)
    CleanMeta =
        Table.TransformColumns(
            Unpivoted,
            {{"Args", each if _ = null then null else Text.From(_), type text}}
        ),

    // Pivot metrics wide
    Pivoted =
        Table.Pivot(
            CleanMeta,
            List.Distinct(CleanMeta[Args]),
            "Args",
            "Value"
        ),

    // Clean hierarchy headers (safe even if only total0/group1)
    GroupsRenamed =
        rename_rbics_group_headers(Pivoted, false),

    // Parse Date Range into Start/End dates (template function)
    Dates =
        format_daterange(GroupsRenamed),

    // Horizon label
    AddHorizon =
        Table.AddColumn(Dates, "Horizon", each "User Defined Horizon", type text),

    // Template: Start Date "Total" -> null, then type as date
    StartFix =
        Table.ReplaceValue(AddHorizon, "Total", null, Replacer.ReplaceValue, {"Start Date"}),

    Typed =
        Table.TransformColumnTypes(StartFix, {{"Start Date", type date}}),

    // Add composite key (template function)
    Keyed =
        add_key(Typed)
in
    Keyed


// ============================================================================
// B) fnFormat2FA_Snapshot  (reusable function)
// ============================================================================
// Function query name: fnFormat2FA_Snapshot
//
// Reused for each single-horizon table: MTD, QTD, YTD, 3M, 1AM.
// Caller passes the raw EC source + horizon label string.
// ----------------------------------------------------------------------------

// fnFormat2FA_Snapshot
(Source as table, Horizon as text) as table =>
let
    Renamed =
        Table.RenameColumns(
            Source,
            {{"total0","Sector"}, {"group1","Company Name"}},
            MissingField.Ignore
        ),

    WithSymbol =
        add_symbol(Renamed, "Symbol", "group3"),

    WithID =
        Table.AddColumn(
            WithSymbol,
            "ID",
            each
                let
                    s = Record.FieldOrDefault(_, "Symbol", null),
                    t = Record.FieldOrDefault(_, "Ticker", null)
                in
                    if s <> null and Text.Trim(Text.From(s)) <> ""
                    then Text.From(s)
                    else if t <> null then Text.From(t)
                    else null,
            type text
        ),

    Unpivoted =
        unpivot_columns(WithID, {"Date Range","VS","Args"}, true),

    CleanMeta =
        Table.TransformColumns(
            Unpivoted,
            {{"Args", each if _ = null then null else Text.From(_), type text}}
        ),

    Pivoted =
        Table.Pivot(
            CleanMeta,
            List.Distinct(CleanMeta[Args]),
            "Args",
            "Value"
        ),

    GroupsRenamed =
        rename_rbics_group_headers(Pivoted, false),

    Dates =
        format_daterange(GroupsRenamed),

    AddHorizon =
        Table.AddColumn(Dates, "Horizon", each Horizon, type text),

    Keyed =
        add_key(AddHorizon)
in
    Keyed


// --- Snapshot caller examples ---------------------------------------------------
// Each is its own query. Swap the raw source + horizon label.

// Query: 2FA - MTD (Formatted)
// let
//     Source = #"2 Factor Brinson - MTD - Raw",
//     Result = fnFormat2FA_Snapshot(Source, "MTD")
// in
//     Result

// Query: 2FA - QTD (Formatted)
// let
//     Source = #"2 Factor Brinson - QTD - Raw",
//     Result = fnFormat2FA_Snapshot(Source, "QTD")
// in
//     Result

// Query: 2FA - YTD (Formatted)
// let
//     Source = #"2 Factor Brinson - YTD - Raw",
//     Result = fnFormat2FA_Snapshot(Source, "YTD")
// in
//     Result

// Query: 2FA - 3M (Formatted)
// let
//     Source = #"2 Factor Brinson - 3M - Raw",
//     Result = fnFormat2FA_Snapshot(Source, "3M")
// in
//     Result

// Query: 2FA - 1AM (Formatted)
// let
//     Source = #"2 Factor Brinson - 1AM - Raw",
//     Result = fnFormat2FA_Snapshot(Source, "1AM")
// in
//     Result


// ============================================================================
// C) 2FA – Multi-Horizon Combined
// ============================================================================
// Query name: 2FA - Multi Horizon (Formatted)
//
// Combines all snapshot horizons + UDH "Total" slice.
// UDH Total slice: keep only the Total row, drop time-series date fields.
// ----------------------------------------------------------------------------

let
    // UDH Total slice: keep only the Total row, drop time-series date fields + Date Range
    UDH_Total =
        Table.SelectColumns(
            Table.SelectRows(#"2FA - UDH (Formatted)", each ([Date Range] = "Total")),
            List.RemoveItems(
                Table.ColumnNames(#"2FA - UDH (Formatted)"),
                {"Start Date","End Date","Date Range"}
            )
        ),

    Combined =
        Table.Combine(
            {
                #"2FA - 3M (Formatted)",
                #"2FA - MTD (Formatted)",
                #"2FA - 1AM (Formatted)",
                #"2FA - QTD (Formatted)",
                #"2FA - YTD (Formatted)",
                UDH_Total
            }
        )
in
    Combined


// ============================================================================
// NOTES
// ============================================================================
// ID column: Symbol-first, Ticker fallback.
//   To swap to Ticker-first, invert the if/else in WithID in both
//   the UDH query (A) and fnFormat2FA_Snapshot (B).
//
// Column naming: These patterns assume the unpivoted metric key column is
//   named "Args". If raw EC output uses "Attribute" instead, swap
//   {"Date Range","VS","Args"} -> {"Date Range","VS","Attribute"}
//   in the unpivot_columns and CleanMeta/Pivoted steps.
// ============================================================================
