@param String name
@param String label
@param java.util.List<String> options
@param String selected
<span class="jobs-select">
  <select id="jobs-${name}" name="${name}" aria-label="${label}">
    <option value="">Alle</option>
    @if(selected != null && !selected.isBlank() && !options.contains(selected))
      <option value="${selected}" selected>${selected}</option>
    @endif
    @for(var option : options)
      <option value="${option}" selected="${option.equals(selected)}">${option}</option>
    @endfor
  </select>
</span>
