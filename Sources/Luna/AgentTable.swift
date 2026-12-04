import Foundation

extension PageScripts {
    /// A bounded snapshot of one visible, ordinary HTML table. Keep the
    /// header and rows in the same WebKit evaluation so a rerender cannot
    /// mix headers from one document with data from another.
    static func table(name: String, limit: Int) -> String {
        call(#"""
        (function (name, limit) {
          const fail = (error, message) => JSON.stringify({error, message});
          const title = t => (t.getAttribute('aria-label') || t.caption?.innerText || '').trim();
          let table;
          for (const t of document.querySelectorAll('table')) {
            if (!visible(t) || (name && title(t) !== name)) continue;
            if (table) return fail('ambiguous_target', 'More than one visible table matches');
            table = t;
          }
          if (!table) return fail('not_found', 'No visible table matches');
          const headers = [], rows = [];
          let clipped = false, more = false, scanned = 0;
          for (const row of table.rows) {
            if (++scanned > 2000) { more = true; break; }
            if (!visible(row)) continue;
            if (row.cells.length > 24) return fail('unsupported_table', 'More than 24 columns');
            const heading = !headers.length && !rows.length && row.cells.length > 0 &&
              Array.from(row.cells).every(c => c.tagName === 'TH');
            if (!heading && rows.length === limit) { more = true; break; }
            const values = [];
            for (const cell of row.cells) {
              if (cell.colSpan !== 1 || cell.rowSpan !== 1)
                return fail('unsupported_table', 'Merged cells require a section read');
              const sensitive = cell.isContentEditable ||
                cell.querySelector('input,textarea,select,[contenteditable],iframe');
              const text = !visible(cell) ? '' : sensitive ? '[withheld]' : cell.innerText.trim();
              if (text.length > 160) clipped = true;
              values.push(text.slice(0, 160));
            }
            if (heading)
              headers.push(...values);
            else rows.push(values);
          }
          return JSON.stringify({headers, rows, more, clipped, url:location.href});
        })
        """#, [name, limit])
    }
}
