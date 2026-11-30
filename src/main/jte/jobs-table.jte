@param ch.so.agi.datahub.model.JobPage result
@param ch.so.agi.datahub.model.JobSearch search
@param ch.so.agi.datahub.service.JobResponseService.FilterOptions filters
@param String previous
@param String next
@param String context
<div id="jobs-table">
  <form action="${context}/jobs" method="get" hx-get="${context}/jobs/table" hx-trigger="change" hx-push-url="true">
    <div class="jobs-toolbar">
      <a id="jobs-reset" href="${context}/jobs" hx-get="${context}/jobs/table" hx-push-url="true">Filter löschen</a>
      <label for="jobs-sort">Sortierung</label>
      <span class="jobs-select">
        <select id="jobs-sort" name="sort">
          <option value="date-desc" selected="${"date-desc".equals(search.sort())}">Neueste zuerst</option>
          <option value="date-asc" selected="${"date-asc".equals(search.sort())}">Älteste zuerst</option>
          <option value="theme" selected="${"theme".equals(search.sort())}">Thema A–Z</option>
          <option value="operat" selected="${"operat".equals(search.sort())}">Operat A–Z</option>
        </select>
      </span>
      <noscript><button type="submit">Filtern</button></noscript>
    </div>
    <div class="jobs-table-scroll" role="region" aria-label="Lieferungen" tabindex="0">
      <table class="jobs-list">
        <colgroup>
          <col class="jobs-col-organisation"><col class="jobs-col-name"><col class="jobs-col-name">
          <col class="jobs-col-position"><col class="jobs-col-status"><col class="jobs-col-status">
          <col class="jobs-col-status"><col class="jobs-col-mail"><col class="jobs-col-log"><col class="jobs-col-date">
        </colgroup>
        <thead>
          <tr>
            <th scope="col">Organisation</th><th scope="col">Thema</th><th scope="col">Operat</th>
            <th scope="col">Position</th><th scope="col">Lieferung</th><th scope="col">Validierung</th>
            <th scope="col">Übernahme</th><th scope="col">E-Mail</th><th scope="col">Logdatei</th><th scope="col">Lieferdatum</th>
          </tr>
          <tr class="jobs-filters">
            <td>@template.jobs-filter(name="organisation", label="Organisation", options=filters.organisations(), selected=search.organisation())</td>
            <td>@template.jobs-filter(name="theme", label="Thema", options=filters.themes(), selected=search.theme())</td>
            <td>@template.jobs-filter(name="operat", label="Operat", options=filters.operats(), selected=search.operat())</td>
            <td></td>
            <td>@template.jobs-filter(name="status", label="Lieferung", options=java.util.List.of("ENQUEUED", "PROCESSING", "SUCCEEDED", "FAILED"), selected=search.status())</td>
            <td>@template.jobs-filter(name="validationStatus", label="Validierung", options=java.util.List.of("DONE", "FAILED"), selected=search.validationStatus())</td>
            <td colspan="4"></td>
          </tr>
        </thead>
        <tbody>
          @if(result.rows().isEmpty())
            <tr><td colspan="10" class="jobs-empty">Keine Lieferungen gefunden.</td></tr>
          @endif
          @for(var job : result.rows())
            <tr>
              <td>${job.organisation()}</td>
              <td>${job.theme()}</td>
              <td>${job.operat()}</td>
              <td>@if(job.queuePosition() != null)<span class="badge-warning">${job.queuePosition()}</span>@endif</td>
              <td><span class='${"SUCCEEDED".equals(job.status()) ? "badge-done" : "FAILED".equals(job.status()) ? "badge-failed" : "badge-job-status"}'>${job.status()}</span></td>
              <td>@if(job.validationStatus() != null)<span class='${"DONE".equals(job.validationStatus()) ? "badge-done" : "badge-failed"}'>${job.validationStatus()}</span>@endif</td>
              <td><span class='${"DELIVERED".equals(job.deliveryStatus()) ? "badge-done" : "FAILED".equals(job.deliveryStatus()) ? "badge-failed" : "badge-job-status"}'>${job.deliveryStatus()}</span></td>
              <td>${job.notificationStatus()}</td>
              <td>@if(job.logFileLocation() != null)<a href="${job.logFileLocation()}" target="_blank" rel="noopener">${job.message() == null ? "Protokoll" : "Abgelaufen"}</a>@endif</td>
              <td class="jobs-date">${job.createdAt() == null ? "" : job.createdAt().format(java.time.format.DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss"))}</td>
            </tr>
          @endfor
        </tbody>
      </table>
    </div>
  </form>
  <nav class="jobs-pagination" aria-label="Seitennavigation">
    <span>${result.count()} ${result.count() == 1 ? "Lieferung" : "Lieferungen"}</span>
    @if(result.hasPrevious())
      <a href="${previous}" hx-get="${previous.replace("/jobs?", "/jobs/table?")}" hx-push-url="true">Zurück</a>
    @endif
    @if(result.hasNext())
      <a href="${next}" hx-get="${next.replace("/jobs?", "/jobs/table?")}" hx-push-url="true">Weiter</a>
    @endif
  </nav>
</div>
