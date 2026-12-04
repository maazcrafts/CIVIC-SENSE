const metrics = [
  { label: "New reports", value: "—", note: "Connect API to load current data" },
  { label: "Under review", value: "—", note: "Reports awaiting triage" },
  { label: "In progress", value: "—", note: "Assigned to municipal teams" },
  { label: "Resolved", value: "—", note: "Completed reports" },
];

const navigation = ["Overview", "Complaints", "Map view", "Departments", "Analytics", "Settings"];

export default function App() {
  return (
    <div className="app-shell">
      <aside className="sidebar">
        <div className="brand"><span className="brand-mark">CS</span><span>CIVIC <b>SENSE</b></span></div>
        <p className="sidebar-label">WORKSPACE</p>
        <nav aria-label="Main navigation">
          {navigation.map((item, index) => (
            <a className={index === 0 ? "nav-link active" : "nav-link"} href="#" key={item} aria-current={index === 0 ? "page" : undefined}>
              <span className="nav-dot" />{item}
            </a>
          ))}
        </nav>
        <div className="sidebar-footer"><span className="status-dot" /> Development scaffold</div>
      </aside>

      <main className="main-content">
        <header className="topbar">
          <div><p className="eyebrow">MUNICIPAL OPERATIONS</p><h1>Authority overview</h1></div>
          <div className="user-chip"><span className="avatar">A</span><span><b>Authority user</b><small>Authentication pending</small></span></div>
        </header>

        <section className="intro-row">
          <div><h2>Civic issue dashboard</h2><p>Review incoming reports and monitor resolution activity across your jurisdiction.</p></div>
          <span className="environment-tag">FOUNDATION BUILD</span>
        </section>

        <section className="metric-grid" aria-label="Complaint summary">
          {metrics.map((metric) => (
            <article className="metric-card" key={metric.label}>
              <p>{metric.label}</p><strong>{metric.value}</strong><small>{metric.note}</small>
            </article>
          ))}
        </section>

        <section className="content-grid">
          <article className="panel complaints-panel">
            <div className="panel-heading"><div><h3>Recent complaints</h3><p>Latest reports submitted by citizens</p></div><button type="button" disabled>View all</button></div>
            <div className="empty-state"><div className="empty-icon">◎</div><b>No complaint data connected</b><p>Connect this dashboard to the FastAPI complaints endpoint to display live reports.</p><code>GET /api/v1/complaints</code></div>
          </article>
          <article className="panel actions-panel">
            <div className="panel-heading"><div><h3>Next integrations</h3><p>Remaining dashboard foundation work</p></div></div>
            <ul className="task-list">
              <li><span>01</span><div><b>Authentication and roles</b><small>Verify Supabase JWTs in FastAPI</small></div></li>
              <li><span>02</span><div><b>Complaint work queue</b><small>Filters, status updates and assignment</small></div></li>
              <li><span>03</span><div><b>Geospatial map</b><small>PostGIS-backed issue locations</small></div></li>
              <li><span>04</span><div><b>Audit and analytics</b><small>Track actions and service performance</small></div></li>
            </ul>
          </article>
        </section>
        <footer className="page-footer">CIVIC SENSE · Authority Console · Initial frontend scaffold</footer>
      </main>
    </div>
  );
}
