@param ch.so.agi.datahub.model.JobPage result
@param ch.so.agi.datahub.model.JobSearch search
@param ch.so.agi.datahub.service.JobResponseService.FilterOptions filters
@param String previous
@param String next
@param String context
<!doctype html>
<html lang="de-CH">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Datahub – Lieferungen</title>
  <link rel="stylesheet" href="${context}/css/datahub.css">
  <script src="${context}/js/htmx.min.js" defer></script>
  <meta name="htmx-config" content='{"allowEval":false,"allowScriptTags":false}'>
</head>
<body>
  <main class="jobs-page">
    <header class="jobs-header">Datahub</header>
    <h1>Lieferungen</h1>
    <p class="jobs-period">Letzte 14 Tage</p>
    <div id="jobs-view" hx-target="#jobs-table" hx-swap="outerHTML focus-scroll:true" hx-sync="this:replace">
      @template.jobs-table(result=result, search=search, filters=filters, previous=previous, next=next, context=context)
    </div>
  </main>
</body>
</html>
