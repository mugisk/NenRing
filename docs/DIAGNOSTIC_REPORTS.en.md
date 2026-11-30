# Compatibility reports and diagnostic files

[日本語](DIAGNOSTIC_REPORTS.md) · [Documentation](README.en.md)

You can report which SSD data NenRing can read on your Mac. These reports help identify differences across Mac models, SSD capacities and macOS versions. A workload test or `sysdiagnose` is not required to submit a report.

## Share a report

Open **Settings → General → Application → Diagnostic report → Share…**. You can either share a compatibility summary or attach a diagnostic JSON file.

### Report compatibility

- **Copy summary** — Copies the displayed summary to the clipboard.
- **Open draft on GitHub** — Passes the summary to GitHub and opens an issue draft. You can edit it before posting, and it becomes public only when you submit it.

“No saved reading” means no reading is on record. If the latest Direct FTL attempt is known to have failed for the selected SSD, the summary also reports that failure.

### Share diagnostic file

1. **Review the JSON.** Inspect the full JSON in the preview. Device values outside the accepted formats and checked fields containing known device identifiers are replaced in full with `[REDACTED]`. Counts by field exclude identifiers omitted by design.
2. **Save the JSON.** Choose **Save…** to save the exact JSON shown. Use **Show in Finder** to locate the file and remove any additional fields you prefer not to share.
3. **Open a GitHub issue.** Choose **Open an issue on GitHub** to open the form with model, capacity and macOS information prefilled in the title. The app does not attach the file automatically. Attach the saved JSON in the **Diagnostic report** field, review and check the sharing confirmation and submit.

### Before you post

- A GitHub account is required to post. Your username, issue text and attachments will be public.
- A report is useful even without Direct FTL. Do not fill missing values with `0`.
- If acquisition failed, describe what the screen showed and how to reproduce it.
- Do not repeat administrator authentication for the sake of a report.

## Included information and privacy

You can review each value in the preview before saving a diagnostic file.

### What the report includes

- **Mac and app** — Mac model, CPU, macOS build number and NenRing version
- **SSD and usage** — SSD model, firmware, logical capacity, SMART usage counters and temperature
- **Measurement details** — The version and exit status of the collection tool (`smartctl`), the combination of instruments observed, and any available NAND configuration and FTL summary

Additional details:

- Dates in the report use Coordinated Universal Time (UTC) and omit the time of day.
- The FTL summary includes only records whose device ID matches the selected SMART device. Records with an unknown device and FTL history when SMART is unavailable are omitted. Original history is preserved.

### What is excluded and what not to attach

- The report contains no serial numbers, device IDs or device paths, and the app never sends it automatically.
- Nevertheless, the combination of model, configuration and usage can help identify a unit, so the report is not described as completely anonymous.
- Do not attach raw SMART JSON, ASP probe output, full `sysdiagnose` archives or logs in addition to the report.

### How `asptool` logs and `sysdiagnose` are handled

For environments checked against an `asptool` log, the report contains only four items:

- macOS build number
- macOS version
- firmware
- log date

You can delete these records in **Settings → Research**. Future reports omit deleted records.

- **`asptool_snapshot.log` contents are not included.** The log holds thousands of lines of internal SSD counters, such as write totals, P/E, bad blocks, RAID recovery statistics, write cache histograms and boot times after unclean shutdowns, which amount to a detailed usage history. It does not need to be attached to an issue; if you share it for another purpose, review its contents first.
- **Do not share a full `sysdiagnose` archive.** It also contains system logs, the process list and network state. NenRing copies only `asptool_snapshot.log` out of the archive.
