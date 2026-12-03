async function cargarModulos3y4() {
  const [lotes, plantas, actas, tarifas, tickets, pallets, conts] = await Promise.all([
    fetch('/api/lotes').then(r => r.json()),
    fetch('/api/plantas').then(r => r.json()),
    fetch('/api/actas').then(r => r.json()),
    fetch('/api/tarifas').then(r => r.json()),
    fetch('/api/tickets').then(r => r.json()),
    fetch('/api/pallets').then(r => r.json()),
    fetch('/api/contenedores').then(r => r.json())
  ]);

  document.getElementById('sel-lote-ticket').innerHTML = lotes.map(l => `<option value="${l.id_lote}">${l.codigo_lote} (${l.estado})</option>`).join('');
  const optPlantas = plantas.map(p => `<option value="${p.id_planta}">${p.nombre_planta}</option>`).join('');
  document.getElementById('sel-planta-ticket').innerHTML = optPlantas;
  document.getElementById('sel-planta-pallet').innerHTML = optPlantas;
  document.getElementById('sel-acta-ticket').innerHTML = actas.map(a => `<option value="${a.id_acta}">Acta #${a.id_acta} - ${a.codigo_lote}</option>`).join('');
  document.getElementById('sel-tarifa-ticket').innerHTML = tarifas.map(t => `<option value="${t.id_tarifa}">${t.nombre_comun} - ${t.calibre_promedio} (S/${t.precio_por_kg})</option>`).join('');

  const optTickets = tickets.map(t => `<option value="${t.id_ticket}">Ticket #${t.id_ticket} - ${t.codigo_lote} (${t.estado_ticket})</option>`).join('');
  document.getElementById('sel-ticket-eval').innerHTML = optTickets;
  document.getElementById('sel-ticket-pt').innerHTML = optTickets;

  document.getElementById('tabla-tickets').innerHTML = tickets.map(t => `
    <tr>
      <td>${t.id_ticket}</td><td>${t.codigo_lote}</td><td>${t.nombre_planta}</td>
      <td>${t.peso_bruto}</td><td>${t.tara}</td>
      <td>${t.porcentaje_descarte ?? '-'}%</td><td>${t.causa_descarte ?? '-'}</td>
      <td><strong>${t.peso_neto_pagable ?? '-'}</strong></td><td>${t.estado_ticket}</td>
    </tr>`).join('');

  const optPallets = pallets.map(p => `<option value="${p.id_pallet}">${p.codigo_trazabilidad} (${p.peso_neto_kg} kg)</option>`).join('');
  document.getElementById('sel-pallet-pt').innerHTML = optPallets;
  document.getElementById('sel-pallet-cp').innerHTML = optPallets;
  document.getElementById('sel-cont-cp').innerHTML = conts.map(c => `<option value="${c.id_contenedor}">${c.codigo_contenedor} (${c.puerto_destino})</option>`).join('');
}

document.addEventListener('DOMContentLoaded', () => {
  cargarModulos3y4().catch(e => mostrarAlerta(e.message, true));

  enviarForm('form-ticket', '/api/tickets', d => ({
    id_lote: +d.id_lote, id_planta: +d.id_planta, id_acta: +d.id_acta, id_tarifa: +d.id_tarifa,
    peso_bruto: +d.peso_bruto, tara: +d.tara
  }));
  enviarForm('form-evaluacion', '/api/evaluaciones', d => ({
    id_ticket: +d.id_ticket, porcentaje_descarte: +d.porcentaje_descarte,
    causa_descarte: d.causa_descarte, observaciones: d.observaciones || null
  }));
  enviarForm('form-pallet', '/api/pallets', d => ({
    id_planta: +d.id_planta, tipo_codigo: d.tipo_codigo
  }));
  enviarForm('form-pallet-ticket', '/api/pallets/asignar-ticket', d => ({
    id_pallet: +d.id_pallet, id_ticket: +d.id_ticket, peso_kg: +d.peso_kg, cajas: +d.cajas
  }));
  enviarForm('form-contenedor', '/api/contenedores', d => ({
    codigo_contenedor: d.codigo_contenedor.trim().toUpperCase(),
    puerto_salida: d.puerto_salida.trim(), naviera: d.naviera.trim(),
    temperatura_c: +d.temperatura_c, puerto_destino: d.puerto_destino.trim()
  }));
  enviarForm('form-contenedor-pallet', '/api/contenedores/asignar-pallet', d => ({
    id_contenedor: +d.id_contenedor, id_pallet: +d.id_pallet
  }));

  document.getElementById('form-trazabilidad').addEventListener('submit', async (e) => {
    e.preventDefault();
    const tipo = document.getElementById('traza-tipo').value;
    const codigo = encodeURIComponent(document.getElementById('traza-codigo').value.trim());
    try {
      const res = await fetch(`/api/trazabilidad?tipo=${tipo}&codigo=${codigo}`);
      const rows = await res.json();
      if (!res.ok) throw new Error(rows.detail || 'Error al consultar trazabilidad');
      document.getElementById('tabla-trazabilidad').innerHTML = rows.length
        ? rows.map(r => `
            <tr>
              <td><strong>${r.codigo_contenedor}</strong></td>
              <td>${r.naviera} -> ${r.puerto_destino} (${r.temperatura_reefer_c}°C)</td>
              <td>${r.codigo_trazabilidad} (${r.numero_cajas} cajas)</td>
              <td>#${r.id_ticket}</td>
              <td>${r.codigo_lote} (${r.cultivo} ${r.variedad})</td>
              <td>${r.codigo_catastral} - ${r.sector_agricola}</td>
              <td>${r.productor} (${r.cooperativa || r.tipo_asociacion})</td>
            </tr>`).join('')
        : '<tr><td colspan="7">Sin resultados.</td></tr>';
    } catch (err) {
      mostrarAlerta(err.message, true);
    }
  });
});
