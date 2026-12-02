/* Cross-view selection and preference weighting run entirely in the browser. */
window.HTMLWidgets.addPostRenderHandler(function () {
  const byId = id => document.getElementById(id);
  const payloadNode = byId('nyc-payload');
  if (!payloadNode || payloadNode.dataset.ready) return;
  const payload = JSON.parse(payloadNode.textContent);

  // The same 25 borough x category groups: position, area and color encode attributes.
  const bubble = byId('b-noise-bubble');
  const profileBorough = byId('b-profile-borough');
  const profileType = byId('b-profile-type');
  const profileDetail = byId('b-profile-detail');
  const noiseTypes = Object.keys(payload.bNoiseColors);
  let visibleNoiseProfiles = payload.bNoiseProfiles;
  let selectedNoiseProfiles = visibleNoiseProfiles;
  const profileKey = row => row.borough + '|' + row.type;
  const number = (value, digits = 1) => Number(value).toLocaleString('en-US', {
    minimumFractionDigits: digits, maximumFractionDigits: digits
  });
  const profileHover = row => `${row.borough} · ${row.type}<br>Night/day: ${number(row.night_multiplier, 2)}×` +
    `<br>Weekend/weekday: ${number(row.weekend_multiplier, 2)}×<br>Annual reports / 1,000: ${number(row.annual_rate)}` +
    `<br>Monthly CV: ${number(row.monthly_cv, 3)}<br>${number(row.calls, 0)} reports · ${number(row.residents, 0)} ACS residents`;

  function showProfileDetail() {
    const row = selectedNoiseProfiles.find(row => profileKey(row) === profileDetail.value);
    const readout = byId('b-profile-readout');
    if (!row) { readout.textContent = 'No matching groups · Reset all to clear filters'; return; }
    readout.textContent = `${number(row.annual_rate)} / 1,000 · Night/day ${number(row.night_multiplier, 2)}× · ` +
      `Weekend/weekday ${number(row.weekend_multiplier, 2)}× · CV ${number(row.monthly_cv, 3)}`;
    readout.title = `${number(row.calls, 0)} reports · ${number(row.residents, 0)} ACS residents`;
    readout.style.borderLeftColor = payload.bNoiseColors[row.type];
  }

  function refreshProfileSelection(keys = null) {
    selectedNoiseProfiles = keys === null ? visibleNoiseProfiles :
      visibleNoiseProfiles.filter(row => keys.includes(profileKey(row)));
    byId('b-profile-status').textContent = `${selectedNoiseProfiles.length} / ${visibleNoiseProfiles.length} groups`;
    const previous = profileDetail.value;
    profileDetail.replaceChildren(...selectedNoiseProfiles.map(row => {
      const option = document.createElement('option');
      option.value = profileKey(row); option.textContent = row.borough + ' · ' + row.type;
      return option;
    }));
    profileDetail.disabled = !selectedNoiseProfiles.length;
    if (selectedNoiseProfiles.some(row => profileKey(row) === previous)) profileDetail.value = previous;
    showProfileDetail();
  }

  function filterNoiseProfiles() {
    visibleNoiseProfiles = payload.bNoiseProfiles.filter(row =>
      (profileBorough.value === 'All boroughs' || row.borough === profileBorough.value) &&
      (profileType.value === 'All types' || row.type === profileType.value));
    const groups = noiseTypes.map(type => visibleNoiseProfiles.filter(row => row.type === type));
    Plotly.restyle(bubble, {
      x: groups.map(rows => rows.map(row => row.night_multiplier)),
      y: groups.map(rows => rows.map(row => row.weekend_multiplier)),
      'marker.size': groups.map(rows => rows.map(row => row.annual_rate)),
      customdata: groups.map(rows => rows.map(profileKey)),
      text: groups.map(rows => rows.map(profileHover)),
      selectedpoints: groups.map(() => null), visible: groups.map(() => true)
    }).then(() => refreshProfileSelection());
    const labels = payload.bBubbleLabels.filter(label => visibleNoiseProfiles.some(row =>
      Math.abs(row.night_multiplier - label.x) < 1e-7 && Math.abs(row.weekend_multiplier - label.y) < 1e-7));
    Plotly.relayout(bubble, {selections: [], annotations: labels});
  }
  bubble.on('plotly_selected', event => {
    refreshProfileSelection(event ? event.points.map(point => point.customdata) : null);
  });
  bubble.on('plotly_deselect', () => refreshProfileSelection());
  bubble.on('plotly_click', event => {
    const key = event.points[0]?.customdata;
    if (!key) return;
    Plotly.restyle(bubble, {selectedpoints: bubble.data.map(trace =>
      trace.customdata.map((value, i) => value === key ? i : -1).filter(i => i >= 0))});
    refreshProfileSelection([key]);
    byId('b-profile-readout').closest('details').open = true;
  });
  profileBorough.addEventListener('change', filterNoiseProfiles);
  profileType.addEventListener('change', filterNoiseProfiles);
  profileDetail.addEventListener('change', showProfileDetail);
  byId('b-profile-reset').addEventListener('click', () => {
    profileBorough.value = 'All boroughs'; profileType.value = 'All types'; filterNoiseProfiles();
  });
  refreshProfileSelection();

  // The map can select every eligible tract; the boxplot can select its outlier points.
  const bTracts = new Map(payload.bNoiseTracts.map(row => [row.GEOID, row]));
  const bBox = byId('b-noise-tract-box');
  let bMapOutline = null;
  function selectBTract(id) {
    const tract = bTracts.get(id);
    const map = window.nycMaps?.['b-noise-map'];
    if (!tract || !map) return;
    const polygon = map.layerManager.getLayer('shape', id);
    if (bMapOutline) map.removeLayer(bMapOutline);
    bMapOutline = polygon ? L.geoJSON(polygon.toGeoJSON(), {
      style: {color: '#FFC567', weight: 3, fill: false, interactive: false}, interactive: false
    }).addTo(map) : null;
    if (polygon && !map.getBounds().contains(polygon.getBounds().getCenter())) map.panTo(polygon.getBounds().getCenter());
    const hover = `${tract.label}<br>${number(tract.night_count, 0)} night reports · ${number(tract.population, 0)} residents` +
      `<br>${number(tract.borough_share * 100)}% of eligible borough night reports`;
    Plotly.restyle(bBox, {x: [[tract.borough]], y: [[tract.night_rate]],
      customdata: [[id]], text: [[hover]], visible: true}, [5]);
    byId('b-tract-status').textContent = `${tract.label} · ${number(tract.night_rate)} / 1,000 · ` +
      `${number(tract.borough_share * 100)}% of borough night reports`;
    byId('b-tract-status').dataset.geoid = id;
  }
  bBox.on('plotly_click', event => {
    const point = event.points[0];
    const id = point.customdata || (Number.isInteger(point.pointNumber) ? point.data.customdata?.[point.pointNumber] : null);
    if (typeof id === 'string') selectBTract(id);
  });
  byId('b-tract-hotspot').addEventListener('click', () => selectBTract('36005042000'));
  byId('b-tract-clear').addEventListener('click', () => {
    const map = window.nycMaps?.['b-noise-map'];
    if (map && bMapOutline) map.removeLayer(bMapOutline);
    bMapOutline = null;
    Plotly.restyle(bBox, {visible: false}, [5]);
    byId('b-tract-status').textContent = 'Click map or outlier to link';
    delete byId('b-tract-status').dataset.geoid;
  });

  const clock = byId('b-noise-clock');
  const profile = byId('b-noise-hour');
  const noiseType = byId('noise-type');
  const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  let selectedDay = -1;

  function profileFor(indices, counts) {
    const denominator = indices.reduce((sum, i) => sum + payload.days[i], 0);
    return counts[0].map((_, hour) => indices.reduce((sum, i) => sum + counts[i][hour], 0) / denominator);
  }

  function showNoise() {
    const data = payload.noise[noiseType.value];
    const weekday = profileFor([0, 1, 2, 3, 4], data.counts);
    const weekend = profileFor([5, 6], data.counts);
    const daily = selectedDay < 0 ? weekday : data.rate[selectedDay];
    const shapes = selectedDay < 0 ? [] : [{
      type: 'rect', xref: 'paper', yref: 'y', x0: 0, x1: 1,
      y0: selectedDay + .55, y1: selectedDay + 1.45, line: { color: '#A67834', width: 2.5 }
    }];
    Plotly.update(clock, { z: [data.rate] }, { shapes });
    Plotly.restyle(profile, {
      y: [weekday, weekend, daily],
      name: ['Weekdays', 'Weekend', days[selectedDay] || 'Selected day'],
      visible: [true, true, selectedDay >= 0]
    });
    byId('noise-status').textContent = selectedDay < 0 ? noiseType.value : `${noiseType.value} · ${days[selectedDay]}`;
    const peak = values => values.indexOf(Math.max(...values));
    const weekdayPeak = peak(weekday);
    const weekendPeak = peak(weekend);
    const hourLabel = hour => String(hour).padStart(2, '0') + ':00';
    byId('b2-finding').textContent = `Peak hour · Weekday ${hourLabel(weekdayPeak)} · Weekend ${hourLabel(weekendPeak)}` +
      (selectedDay < 0 ? '' : ` · ${days[selectedDay]} ${hourLabel(peak(daily))}`);
  }

  noiseType.addEventListener('change', showNoise);
  byId('noise-clear').addEventListener('click', () => { selectedDay = -1; showNoise(); });
  clock.on('plotly_click', event => {
    selectedDay = Number(event.points[0].y) - 1;
    showNoise();
  });
  showNoise();

  const monthlyNoise = byId('b-noise-month');
  const monthlyNight = byId('b-noise-night');
  const monthlyPlots = [monthlyNoise, monthlyNight];
  const originalShapes = monthlyPlots.map(plot => plot.layout.shapes || []);
  const monthNames = ['January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'];

  function selectNoiseMonth(month) {
    monthlyPlots.forEach((plot, i) => {
      const marker = month === null ? [] : [{
        type: 'line', x0: month, x1: month, y0: 0, y1: 1, yref: 'paper',
        line: {color: '#BA7930', width: 2, dash: 'dot'}
      }];
      Plotly.relayout(plot, {shapes: [...originalShapes[i], ...marker]});
    });
    byId('b-month-status').textContent = month === null ?
      'Click a month to link charts' :
      monthNames[month - 1] + ' · ' +
      Math.round(monthlyNoise.data[0].y[month - 1]).toLocaleString('en-US') +
      ' reports per day citywide · ' +
      (100 * monthlyNight.data[0].y[month - 1]).toFixed(1) + '% late-night';
  }
  monthlyPlots.forEach(plot => plot.on('plotly_click', event => {
    selectNoiseMonth(Number(event.points[0].x));
  }));
  byId('b-month-clear').addEventListener('click', () => selectNoiseMonth(null));

  // B3: both panels switch together; other B3 figures retain their stated samples.
  const boroughChangePlot = byId('b-noise-borough-change');
  const boroughChangeSample = byId('b-dumbbell-sample');
  if (boroughChangePlot && boroughChangeSample) {
    const compareLayout = JSON.parse(JSON.stringify(boroughChangePlot.layout));
    boroughChangeSample.addEventListener('change', () => {
      const state = payload.bBoroughComparison[boroughChangeSample.value];
      Plotly.react(boroughChangePlot, state.traces, {
        ...compareLayout, annotations: state.annotations
      }, {displaylogo: false, responsive: true,
          modeBarButtonsToRemove: ['lasso2d', 'select2d']}).then(() => {
        byId('b-dumbbell-status').textContent = state.status;
      });
    });
  }

  const tractInfo = new Map(payload.links.map(t => [t.GEOID, t]));
  const highlights = new Map();

  function showTract(id, mapID, plotID) {
    const tract = tractInfo.get(id);
    if (!tract) return;
    const map = window.nycMaps?.[mapID];
    if (map) {
      const old = highlights.get(mapID);
      if (old && old._map) old.setStyle({ color: '#FFFFFF', weight: .6 });
      const current = map.layerManager.getLayer('shape', id);
      if (current) {
        if (current._map && typeof current.bringToFront === 'function') current.bringToFront();
        current.setStyle({ color: '#BA7930', weight: 3 });
        highlights.set(mapID, current);
      }
    }
    const plot = byId(plotID);
    if (plot && plot.data) {
      const selected = plot.data.map(trace => {
        const index = trace.customdata?.indexOf(id) ?? -1;
        return index < 0 ? [] : [index];
      });
      Plotly.restyle(plot, { selectedpoints: selected, 'selected.marker.opacity': 1, 'unselected.marker.opacity': .17 });
    }
    const isMismatch = plotID === 'd-quadrant';
    const statusEl = byId(isMismatch ? 'd-selection' : 'e-selection');
    if (statusEl) {
      statusEl.textContent = `${tract.label} · ${isMismatch ? tract.quad : 'Profile ' + tract.cluster}`;
    }
  }
  document.addEventListener('nyc-tract-select', event => {
    const choice = event.detail;
    if (choice.map === "b-noise-map") selectBTract(choice.id);
    else showTract(choice.id, choice.map, choice.plot);
  });
  for (const [plot, map] of [['d-quadrant', 'd-quad-map'], ['e-pca', 'e-cluster-map']]) {
    byId(plot).on('plotly_click', ({ points }) => {
      if (points[0].customdata) showTract(points[0].customdata, map, plot);
    });
  }

  // C3: selecting a tract (or its legend) focuses the companion band chart
  // on that borough. The rate summaries remain the full borough-band sample.
  const c3Scatter = byId('c-rail-report');
  const c3Bands = byId('c-rail-bands');
  const c3Status = byId('c3-selection');
  const c3Reset = byId('c3-reset');
  if (c3Scatter && c3Bands && c3Status && c3Reset) {
    const scatterNames = c3Scatter.data.map(trace => trace.name);
    const bandNames = c3Bands.data.map(trace => trace.name);
    function showC3Borough(borough) {
      Plotly.restyle(c3Scatter, { opacity: scatterNames.map(name => !borough || name === borough ? 1 : .12) });
      Plotly.restyle(c3Bands, { visible: bandNames.map(name => !borough || name === borough) })
        .then(() => Plotly.relayout(c3Bands, { 'yaxis.autorange': true }));
      const n = borough ? c3Scatter.data.find(trace => trace.name === borough)?.customdata?.length : 0;
      c3Status.textContent = borough ? `${borough} | ${n.toLocaleString('en-US')} tracts` : 'All boroughs | click a point or legend';
    }
    c3Scatter.on('plotly_click', ({ points }) => showC3Borough(points[0]?.data?.name));
    c3Scatter.on('plotly_legendclick', event => {
      showC3Borough(event.data[event.curveNumber]?.name);
      return false;
    });
    c3Reset.addEventListener('click', () => showC3Borough(null));
  }

  const dimensions = ['cost', 'quiet', 'reports', 'rail'];
  const score = (row, weights) => dimensions.reduce((sum, key, i) => sum + row[key] * weights[i], 0);
  const order = (a, b) => b.score - a.score || a.GEOID.localeCompare(b.GEOID);
  const profiles = payload.profiles;

  // --- Module E3: Same-budget preference switching & turnover ---------------
  const budgetSelect = byId('e-budget-cap');
  const poolSelect = byId('e-pool-size');
  const turnoverPlot = byId('e-turnover');
  const boroShiftPlot = byId('e-boro-shift');
  const eBudgetStatus = byId('e-budget-status');

  const eScenarios = [
    { key: 'bal',   label: 'Balanced',            w: [0, 1 / 3, 1 / 3, 1 / 3] },
    { key: 'quiet', label: 'Less Nighttime Noise', w: [0, 0.70, 0.15, 0.15] },
    { key: 'safe',  label: 'Fewer NYPD Reports',  w: [0, 0.15, 0.70, 0.15] },
    { key: 'rail',  label: 'Closer to Station',   w: [0, 0.15, 0.15, 0.70] }
  ];

  function medianVal(arr) {
    if (!arr.length) return 0;
    const s = arr.slice().sort((a, b) => a - b);
    const m = Math.floor(s.length / 2);
    return s.length % 2 ? s[m] : (s[m - 1] + s[m]) / 2;
  }

  function updateBudgetTurnover() {
    if (!budgetSelect || !poolSelect || !turnoverPlot || !boroShiftPlot) return;
    const capVal = budgetSelect.value;
    const topN = Number(poolSelect.value) || 100;
    const eligible = profiles.filter(row => {
      if (capVal === 'boro') return row.rent <= (payload.boro_med?.[row.borough] ?? 99999);
      return row.rent <= Number(capVal);
    });
    const k = Math.min(topN, eligible.length);
    const sets = {};
    const pools = {};
    eScenarios.forEach(sc => {
      const ranked = eligible.map(row => ({ ...row, score: score(row, sc.w) })).sort(order).slice(0, k);
      pools[sc.key] = ranked;
      sets[sc.key] = new Set(ranked.map(r => r.GEOID));
    });

    const baseSet = sets.bal;
    const switchScens = eScenarios.slice(1);
    const retained = switchScens.map(sc => [...sets[sc.key]].filter(id => baseSet.has(id)).length);
    const entered  = switchScens.map(sc => [...sets[sc.key]].filter(id => !baseSet.has(id)).length);
    const exited   = switchScens.map(sc => [...baseSet].filter(id => !sets[sc.key].has(id)).length);

    Plotly.restyle(turnoverPlot, {
      y: [retained, entered, exited]
    });

    const boroNames = Object.keys(payload.colors);
    const yTraces = boroNames.map(b => eScenarios.map(sc => pools[sc.key].filter(r => r.borough === b).length));
    const textTraces = boroNames.map(b => eScenarios.map(sc => {
      const sub = pools[sc.key].filter(r => r.borough === b);
      if (!sub.length) return `${b}: 0 tracts`;
      const mRent = Math.round(medianVal(sub.map(r => r.rent))).toLocaleString('en-US');
      const mNight = medianVal(sub.map(r => r.night_rate)).toFixed(1);
      const mNypd = medianVal(sub.map(r => r.nypd_rate)).toFixed(1);
      const mRail = Math.round(medianVal(sub.map(r => r.station_m))).toLocaleString('en-US');
      return `${b}: ${sub.length} tracts<br>Med rent: $${mRent} | Night: ${mNight}/1k<br>NYPD: ${mNypd}/1k | Rail: ${mRail} m`;
    }));

    Plotly.restyle(boroShiftPlot, {
      y: yTraces,
      customdata: textTraces
    });

    if (eBudgetStatus) {
      const pcts = entered.map((v, idx) => `${switchScens[idx].label}: ${Math.round(100 * v / k)}%`);
      const capLabel = capVal === 'boro' ? 'Borough-median cap' : `<= $${Number(capVal).toLocaleString('en-US')}`;
      eBudgetStatus.textContent = `${eligible.length.toLocaleString('en-US')} eligible tracts (${capLabel}) · Top-${k} turnover: ${pcts.join(' | ')}`;
    }
  }

  if (budgetSelect && poolSelect) {
    budgetSelect.addEventListener('change', updateBudgetTurnover);
    poolSelect.addEventListener('change', updateBudgetTurnover);
    updateBudgetTurnover();
  }

  // Ensure hidden tab Plotly charts and DataTables resize cleanly when revealed.
  function resizeTabWidgets(container) {
    if (!container) return;
    const plots = container.querySelectorAll('.js-plotly-plot');
    plots.forEach(el => {
      if (window.Plotly && Plotly.Plots) Plotly.Plots.resize(el);
    });
    if (window.jQuery && window.jQuery.fn && window.jQuery.fn.dataTable) {
      window.jQuery(container).find('table.dataTable').each(function () {
        window.jQuery(this).DataTable().columns.adjust();
      });
    }
    window.dispatchEvent(new Event('resize'));
  }

  if (window.jQuery) {
    window.jQuery(document).on('shown.bs.tab', 'a[data-toggle="tab"]', function (e) {
      const targetSel = e.target.getAttribute('href');
      if (targetSel) resizeTabWidgets(document.querySelector(targetSel));
    });
  }

  payloadNode.dataset.ready = 'true';
});
