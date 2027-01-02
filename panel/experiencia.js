// Editor de la experiencia publicada. El borrador nunca lo lee la app.
(() => {
  const nav = document.createElement('button');
  nav.className = 'nav';
  nav.dataset.page = 'experiencia';
  nav.textContent = '⚙ Diseño y contenido';
  document.querySelector('.side').append(nav);
  const page = document.createElement('div');
  page.id = 'experiencia';
  page.className = 'page hidden';
  page.innerHTML = `
    <div class="head"><h1>Diseño y contenido</h1></div>
    <div class="panel">
      <p>Prepará los cambios y publicalos cuando estén listos. La app recibe la última publicación.</p>
      <div class="field"><label>Nombre visible</label><input id="expName"></div>
      <div class="field"><label>Texto de inicio</label><input id="expIntro"></div>
      <div class="field"><label>Logotipo de inicio · enlace HTTPS</label><input id="expLogo" type="url"></div>
      <div class="field"><label>Color de acento</label><input id="expColor" type="color"></div>
      <div class="actions"><button id="expDraft">Guardar borrador</button>
        <button id="expPublish">Publicar cambios</button>
        <button id="expReload" class="alt">Recargar</button>
        <button id="expHistory" class="alt">Versiones anteriores</button></div>
      <p id="expStatus" class="muted"></p>
      <div id="expVersions"></div>
    </div>
    <div id="expLists"></div>`;
  document.querySelector('.content').append(page);
  const dialog = document.createElement('dialog');
  dialog.style.cssText = 'width:min(720px,94vw);max-height:90vh;overflow:auto;background:#102b40;color:#eef8fc;border:1px solid #28506a;border-radius:16px';
  document.body.append(dialog);
  const $e = id => document.getElementById(id);
  const labels = {menus:'Botones y navegación', lecciones:'Lecciones y prácticas', juegos:'Juegos', paginas:'Páginas nuevas'};
  const icons = ['inicio','libro','juego','grupo','radio','progreso','estrella','favorito','musica','video','texto','globo','imagen','ajustes'];
  const builtins = ['inicio','aprender','jugar','comunidad','media','progreso'];
  let config = null, loaded = false;
  for (const id of ['expName','expIntro','expLogo','expColor']) {
    $e(id).addEventListener('input', () => {
      if (!config) return;
      const keys={expName:'nombreApp',expIntro:'inicioTexto',expLogo:'logo',expColor:'acento'};
      config[keys[id]]=$e(id).value;
      status('Cambios locales pendientes de guardar.');
    });
  }
  const ref = id => db.collection('experiencia_app').doc(id);
  const status = t => { $e('expStatus').textContent = t; };
  const uid = () => 'id_' + Date.now().toString(36) + '_' + Math.random().toString(36).slice(2,9);
  const clone = x => JSON.parse(JSON.stringify(x));
  const field = (label, value, type='text') => {
    const wrap = document.createElement('div'); wrap.className='field';
    const l = document.createElement('label'); l.textContent=label;
    const input = document.createElement(type === 'area' ? 'textarea' : 'input');
    if (type !== 'area') input.type=type;
    input.value=value ?? ''; wrap.append(l,input);
    return [wrap,input];
  };
  const select = (label, value, choices) => {
    const [wrap, old] = field(label,'');
    const input=document.createElement('select'); old.replaceWith(input);
    for (const [v,n] of choices) {
      const o=document.createElement('option'); o.value=v; o.textContent=n; input.append(o);
    }
    input.value=value; return [wrap,input];
  };
  const addField = (parent, pair) => { parent.append(pair[0]); return pair[1]; };
  const button = (label, fn, alt=false) => {
    const b=document.createElement('button'); b.type='button'; b.textContent=label;
    if (alt) b.className='alt'; b.onclick=fn; return b;
  };
  const ensure = () => { if (!canEdit()) throw Error('Necesitás permisos de edición.'); };
  function validate(c) {
    const visible=c.menus.filter(m=>m.visible!==false);
    const allowed=new Set([...builtins,...c.paginas.map(p=>'pagina:'+p.id)]);
    if (visible.length<2 || !visible.some(m=>m.destino==='inicio') ||
      new Set(visible.map(m=>m.destino)).size!==visible.length ||
      c.menus.some(m=>!allowed.has(m.destino)||!m.nombre.trim()))
      throw Error('Debe haber al menos dos botones visibles, incluido Inicio, con destinos distintos.');
    for (const item of [...c.lecciones,...c.juegos]) {
      if (!item.nombre.trim()) throw Error('Todas las actividades necesitan nombre.');
      if (item.tipo==='memoria') {
        if (!item.parejas?.length || item.parejas.some(p=>p.length!==2||p.some(x=>!x.trim())))
          throw Error('Cada juego de memoria necesita parejas completas.');
      } else {
        if (!item.preguntas?.length) throw Error('Cada actividad necesita preguntas.');
        for (const q of item.preguntas) {
          if (!q.texto.trim() || !q.correcta.trim() ||
            (q.tipo==='wordBank' ? !q.palabras.length : !q.opciones.includes(q.correcta)))
            throw Error('Revisá las preguntas y sus respuestas correctas.');
        }
      }
    }
    if (JSON.stringify(c).length>450000) throw Error('La configuración supera el tamaño permitido.');
  }
  async function load() {
    try {
      ensure(); status('Cargando…');
      const draft=await ref('borrador').get();
      const published=await ref('publicado').get();
      const saved=draft.exists ? draft.data().json : published.exists ? published.data().json : null;
      config=saved ? JSON.parse(saved) : await (await fetch('experiencia_base.json')).json();
      for (const k of Object.keys(labels)) config[k] ||= [];
      loaded=true; render(); status(saved ? 'Configuración cargada.' : 'Valores iniciales. Guardá y publicá para activarlos.');
    } catch(e) { status('No se pudo cargar: '+e.message); }
  }
  function render() {
    $e('expColor').value=config.acento || '#20c9b5';
    $e('expName').value=config.nombreApp || 'Wichí Fácil';
    $e('expIntro').value=config.inicioTexto || 'Explorá Wichí Fácil';
    $e('expLogo').value=config.logo || '';
    const lists=$e('expLists'); lists.replaceChildren();
    for (const [kind,title] of Object.entries(labels)) {
      const section=document.createElement('div'); section.className='panel';
      const h=document.createElement('h2'); h.textContent=title; section.append(h);
      const items=config[kind];
      items.forEach((item,i)=>{
        const row=document.createElement('div'); row.className='notice';
        const name=document.createElement('strong');
        name.textContent=(item.nombre || item.destino || 'Sin nombre')+
          (kind==='menus' && item.visible===false ? ' · Oculto' : '');
        const actions=document.createElement('div'); actions.className='actions';
        actions.append(button('Editar',()=>edit(kind,i)),
          button('↑',()=>{if(i>0){[items[i-1],items[i]]=[items[i],items[i-1]];render();}},true),
          button('↓',()=>{if(i+1<items.length){[items[i+1],items[i]]=[items[i],items[i+1]];render();}},true),
          button('Quitar',()=>{if(confirm('¿Quitar este elemento del borrador?')){items.splice(i,1);render();}},true));
        row.append(name,actions); section.append(row);
      });
      section.append(button('+ Agregar',()=>edit(kind,-1))); lists.append(section);
    }
  }
  function questionEditor(parent, q) {
    const box=document.createElement('div'); box.className='notice'; parent.append(box);
    const texto=addField(box,field('Pregunta o texto',q.texto));
    const instruccion=addField(box,field('Instrucción',q.instruccion));
    const tipo=addField(box,select('Tipo',q.tipo || 'multipleChoice',[
      ['multipleChoice','Opción múltiple'],['trueFalse','Verdadero / falso'],
      ['wordBank','Ordenar palabras'],['pictureChoice','Selección de imagen / texto']]));
    const opciones=addField(box,field('Opciones, una por línea',(q.opciones||[]).join('\n'),'area'));
    const correcta=addField(box,field('Respuesta correcta',q.correcta));
    const palabras=addField(box,field('Banco de palabras, una por línea',(q.palabras||[]).join('\n'),'area'));
    const audio=addField(box,field('Audio HTTPS opcional',q.audioUrl,'url'));
    box.append(button('Quitar pregunta',()=>box.remove(),true));
    return () => ({texto:texto.value.trim(),instruccion:instruccion.value.trim(),tipo:tipo.value,
      opciones:lines(opciones.value),correcta:correcta.value.trim(),palabras:lines(palabras.value),audioUrl:audio.value.trim()});
  }
  const lines = s => s.split('\n').map(x=>x.trim()).filter(Boolean);
  function edit(kind,i) {
    const item=i<0 ? {id:uid(),visible:true} : clone(config[kind][i]);
    dialog.replaceChildren();
    const h=document.createElement('h2'); h.textContent=labels[kind]; dialog.append(h);
    const nombre=addField(dialog,field('Nombre',item.nombre));
    let collect;
    if(kind==='menus') {
      const used=new Set(config.menus.filter((_,n)=>n!==i).map(m=>m.destino));
      const choices=[...builtins,...config.paginas.map(p=>'pagina:'+p.id)]
        .filter(d=>!used.has(d)).map(d=>[d,d.startsWith('pagina:') ?
          (config.paginas.find(p=>'pagina:'+p.id===d)?.nombre || d) : d]);
      const destino=addField(dialog,select('Destino',item.destino || choices[0]?.[0],choices));
      const icono=addField(dialog,select('Icono',item.icono||'texto',icons.map(x=>[x,x])));
      const [wrap,visible]=field('Visible', '', 'checkbox'); visible.checked=item.visible!==false;
      dialog.append(wrap);
      const [homeWrap,home]=field('Mostrar también en Inicio', '', 'checkbox');
      home.checked=item.accesoInicio!==false; dialog.append(homeWrap);
      collect=()=>({...item,nombre:nombre.value.trim(),destino:destino.value,icono:icono.value,
        visible:visible.checked,accesoInicio:home.checked});
    } else if(kind==='paginas') {
      const texto=addField(dialog,field('Contenido',item.texto,'area'));
      const imagen=addField(dialog,field('Imagen HTTPS opcional',item.imagen,'url'));
      collect=()=>({...item,nombre:nombre.value.trim(),texto:texto.value,imagen:imagen.value.trim()});
    } else {
      const desc=addField(dialog,field('Descripción',item.descripcion,'area'));
      const progreso=addField(dialog,field('Nombre estable para el progreso',item.progreso || item.nombre || ''));
      let tipo=null;
      if(kind==='juegos') tipo=addField(dialog,select('Tipo',item.tipo||'preguntas',[
        ['preguntas','Preguntas'],['memoria','Memoria de parejas']]));
      const pairs=addField(dialog,field('Parejas para memoria, una por línea separada por |',
        (item.parejas||[]).map(p=>p.join(' | ')).join('\n'),'area'));
      const qs=document.createElement('div'); dialog.append(qs);
      const readers=[];
      const add=q=>{const holder=document.createElement('div'); qs.append(holder);
        const read=questionEditor(holder,q); readers.push(()=>holder.isConnected ? read() : null);};
      (item.preguntas||[]).forEach(add);
      dialog.append(button('+ Pregunta',()=>add({})));
      collect=()=>({...item,nombre:nombre.value.trim(),descripcion:desc.value,
        progreso:progreso.value.trim() || nombre.value.trim(),tipo:tipo?.value || 'preguntas',
        parejas:lines(pairs.value).map(l=>l.split('|').map(x=>x.trim())),
        preguntas:readers.map(r=>r()).filter(Boolean)});
    }
    const actions=document.createElement('div'); actions.className='actions';
    actions.append(button('Aplicar al borrador',()=>{
      const value=collect();
      if(!value.nombre) { alert('Ingresá un nombre.'); return; }
      if(i<0) config[kind].push(value); else config[kind][i]=value;
      dialog.close(); render(); status('Cambios locales pendientes de guardar.');
    }),button('Cancelar',()=>dialog.close(),true));
    dialog.append(actions); dialog.showModal();
  }
  async function save(publish) {
    try {
      ensure(); if(!config) throw Error('Primero cargá la configuración.');
      config.acento=$e('expColor').value;
      config.nombreApp=$e('expName').value.trim() || 'Wichí Fácil';
      config.inicioTexto=$e('expIntro').value.trim();
      config.logo=$e('expLogo').value.trim();
      if(config.logo && !config.logo.startsWith('https://')) throw Error('El logotipo debe usar HTTPS.');
      validate(config);
      if(publish && !confirm('¿Publicar estos cambios para todos los usuarios?')) return;
      const json=JSON.stringify(config), batch=db.batch();
      const meta={json,fecha:firebase.firestore.FieldValue.serverTimestamp(),uid:me.uid};
      batch.set(ref('borrador'),meta);
      if(publish) {
        batch.set(ref('publicado'),meta);
        batch.set(db.collection('experiencia_app').doc(),{...meta,tipo:'version'});
      }
      await batch.commit(); status(publish ? 'Publicado correctamente.' : 'Borrador guardado.');
    } catch(e) { status('No se pudo guardar: '+e.message); }
  }
  $e('expDraft').onclick=()=>save(false);
  $e('expPublish').onclick=()=>save(true);
  $e('expReload').onclick=()=>{if(confirm('¿Descartar los cambios locales y recargar?')) load();};
  $e('expHistory').onclick=async()=>{
    try {
      ensure();
      const snap=await db.collection('experiencia_app').where('tipo','==','version').get();
      const versions=snap.docs.map(d=>d.data()).sort((a,b)=>(b.fecha?.seconds||0)-(a.fecha?.seconds||0));
      const target=$e('expVersions'); target.replaceChildren();
      if(!versions.length) target.textContent='Todavía no hay versiones.';
      for(const v of versions) {
        const date=v.fecha?.toDate?.().toLocaleString() || 'Versión';
        target.append(button('Restaurar al borrador · '+date,()=>{
          if(confirm('¿Reemplazar el borrador con esta versión?')) {
            config=JSON.parse(v.json); render(); status('Versión recuperada. Guardá o publicá para conservarla.');
          }
        },true));
      }
    } catch(e) { status('No se pudo cargar el historial: '+e.message); }
  };
  nav.onclick=()=>{
    document.querySelectorAll('[data-page]').forEach(x=>x.classList.toggle('active',x===nav));
    document.querySelectorAll('.page').forEach(x=>x.classList.toggle('hidden',x!==page));
    if(!loaded) load();
  };
})();
