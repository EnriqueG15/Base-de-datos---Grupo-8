function abrirTab(id, btn) {
  document.querySelectorAll('.tab-content').forEach(el => el.classList.remove('active'));
  document.querySelectorAll('.tab-btn').forEach(el => el.classList.remove('active'));
  document.getElementById(id).classList.add('active');
  btn.classList.add('active');
}

function mostrarAlerta(texto, esError = false) {
  const box = document.getElementById('alerta');
  box.textContent = texto;
  box.className = `alerta ${esError ? 'err' : 'ok'}`;
}

async function enviarForm(formId, url, transformFn) {
  document.getElementById(formId).addEventListener('submit', async (e) => {
    e.preventDefault();
    const raw = Object.fromEntries(new FormData(e.target).entries());
    const body = transformFn ? transformFn(raw) : raw;
    try {
      const res = await fetch(url, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(body)
      });
      const data = await res.json();
      if (!res.ok) throw new Error(data.detail || 'Error al guardar');
      mostrarAlerta(data.mensaje, false);
      e.target.reset();
      cargarModulos1y2();
      if (typeof cargarModulos3y4 === 'function') cargarModulos3y4();
    } catch (err) {
      mostrarAlerta(err.message, true);
    }
  });
}

async function cargarModulos1y2() {
  const [coops, prods, parcs, cults, lotes, fitos, insps, apls, actas] = await Promise.all([
    fetch('/api/cooperativas').then(r => r.json()),
    fetch('/api/productores').then(r => r.json()),
    fetch('/api/parcelas').then(r => r.json()),
    fetch('/api/cultivos').then(r => r.json()),
    fetch('/api/lotes').then(r => r.json()),
    fetch('/api/fitosanitarios').then(r => r.json()),
    fetch('/api/inspectores').then(r => r.json()),
    fetch('/api/aplicaciones').then(r => r.json()),
    fetch('/api/actas').then(r => r.json()),
  ]);

  document.getElementById('sel-coop').innerHTML = '<option value="">-- Sin cooperativa --</option>' +
    coops.map(c => `<option value="${c.id_cooperativa}">${c.razon_social}</option>`).join('');
  document.getElementById('sel-prod').innerHTML = prods.map(p => `<option value="${p.id_productor}">${p.nombre_completo}</option>`).join('');
  document.getElementById('sel-parc').innerHTML = parcs.map(p => `<option value="${p.id_parcela}">${p.codigo_catastral} (${p.productor})</option>`).join('');
  document.getElementById('sel-cult').innerHTML = cults.map(c => `<option value="${c.id_cultivo}">${c.nombre_comun} - ${c.variedad}</option>`).join('');

  const optsLotes = lotes.map(l => `<option value="${l.id_lote}">${l.codigo_lote} - ${l.cultivo} (${l.estado})</option>`).join('');
  document.getElementById('sel-lote-fito').innerHTML = optsLotes;
  document.getElementById('sel-lote-acta').innerHTML = optsLotes;
  document.getElementById('sel-fito').innerHTML = fitos.map(f => `<option value="${f.id_fitosanitario}">${f.nombre_comercial} (${f.periodo_carencia_dias} días)</option>`).join('');
  document.getElementById('sel-insp').innerHTML = insps.map(i => `<option value="${i.id_inspector}">${i.nombres} ${i.apellidos}</option>`).join('');

  document.getElementById('tabla-lotes').innerHTML = lotes.map(l =>
    `<tr><td>${l.id_lote}</td><td>${l.codigo_lote}</td><td>${l.codigo_catastral}</td><td>${l.cultivo} ${l.variedad}</td><td>${l.rendimiento_estimado_tn}</td><td><b>${l.estado}</b></td></tr>`
  ).join('');

  document.getElementById('tabla-aplicaciones').innerHTML = apls.map(a =>
    `<tr><td>${a.id_aplicacion}</td><td>${a.codigo_lote}</td><td>${a.nombre_comercial}</td><td>${a.periodo_carencia_dias}</td><td>${a.fecha_aplicacion}</td><td><b>${a.fecha_liberacion}</b></td></tr>`
  ).join('');

  document.getElementById('tabla-actas').innerHTML = actas.map(a =>
    `<tr><td>${a.id_acta}</td><td>${a.codigo_lote}</td><td>${a.inspector}</td><td>${a.fecha_inspeccion}</td><td>${a.fecha_cosecha_planificada}</td><td><b>${a.resultado}</b></td></tr>`
  ).join('');
}

enviarForm('form-cooperativa', '/api/cooperativas', d => ({
  ...d, direccion: d.direccion || null, ubigeo: d.ubigeo || null, telefono: d.telefono || null, correo_electronico: d.correo_electronico || null
}));
enviarForm('form-productor', '/api/productores', d => ({
  ...d, id_cooperativa: d.id_cooperativa ? Number(d.id_cooperativa) : null, cci: d.cci || null
}));
enviarForm('form-parcela', '/api/parcelas', d => ({
  ...d, id_productor: Number(d.id_productor), area_hectareas: Number(d.area_hectareas)
}));
enviarForm('form-lote', '/api/lotes', d => ({
  ...d, id_parcela: Number(d.id_parcela), id_cultivo: Number(d.id_cultivo),
  fecha_poda: d.fecha_poda || null, edad_plantas_anios: Number(d.edad_plantas_anios), rendimiento_estimado_tn: Number(d.rendimiento_estimado_tn)
}));
enviarForm('form-aplicacion', '/api/aplicaciones', d => ({
  ...d, id_lote: Number(d.id_lote), id_fitosanitario: Number(d.id_fitosanitario)
}));
enviarForm('form-acta', '/api/actas', d => ({
  ...d, id_lote: Number(d.id_lote), id_inspector: Number(d.id_inspector)
}));

cargarModulos1y2();