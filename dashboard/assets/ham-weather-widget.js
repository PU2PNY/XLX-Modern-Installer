/* XLXMODERN HAM WEATHER WIDGET V3 */
(() => {
  'use strict';
  const root=document.getElementById('hamWeatherWidget'); if(!root)return;
  const esc=v=>String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
  const locale=document.documentElement.lang||'pt-BR';
  const lang2=locale.toLowerCase().slice(0,2);
  const isPt=lang2==='pt';
  // Imperial units only for English; every other locale keeps metric.
  const us=lang2==='en';
  // es/fr/de/it texts keyed by the English string; pt/en use their own argument.
  const T={"es": {"📡 VHF / UHF TROPO": "📡 VHF / UHF TROPO", "Updated ": "Actualizado ", "Radio blackout": "Apagón de radio", "Precipitation": "Precipitación", "Weather and propagation conditions": "Clima y condiciones de propagación", "Cloud cover": "Nubosidad", "Estimated condition": "Condición estimada", "Solar data: NOAA SWPC. Values outside the update window are hidden so they are not presented as current.": "Datos solares: NOAA SWPC. Los valores fuera de la ventana de actualización se ocultan para no presentarlos como actuales.", "Solar flux SFI": "Flujo solar SFI", "Location source: ": "Fuente de la ubicación: ", "Sunrise": "Amanecer", "Local weather could not be obtained automatically. You can still allow browser location.": "No fue posible obtener el clima local automáticamente. Aún puede permitir la ubicación del navegador.", "Tropospheric potential depends on local weather.": "El potencial troposférico depende del clima local.", "Dew point": "Punto de rocío", "Potential ": "Potencial ", "Pressure": "Presión", "Sunset": "Atardecer", "AMATEUR RADIO": "RADIOAFICIONADOS", "Solar radiation": "Radiación solar", "Wind gusts": "Ráfagas", "Geomagnetic storm": "Tormenta geomagnética", "Humidity": "Humedad", "Wind": "Viento", "Visibility": "Visibilidad", "Kp index": "Índice Kp", "“Potential” does not mean a confirmed opening; it is an early atmospheric indication.": "«Potencial» no significa apertura confirmada; es una indicación atmosférica preliminar.", "☀️ HF PROPAGATION": "☀️ PROPAGACIÓN HF", "🌤️ LOCAL WEATHER": "🌤️ CLIMA LOCAL", " · approximate": " · aproximada", "Current: ": "Actual: ", "Variable conditions": "Condiciones variables", "Stale data hidden": "Dato antiguo oculto", "Unavailable": "No disponible", "Locating...": "Localizando...", "Location unavailable": "Ubicación no disponible", "Weather and propagation could not be loaded now.": "No fue posible cargar el clima y la propagación ahora.", "Permission not granted": "Permiso no concedido", "Use more precise location": "Usar ubicación más precisa", "Use my location": "Usar mi ubicación", "approximate": "aproximada", "feels like ": "sensación ", "Clear sky": "Cielo despejado", "Mainly clear": "Mayormente despejado", "Partly cloudy": "Parcialmente nublado", "Overcast": "Nublado", "Fog": "Niebla", "Rime fog": "Niebla con escarcha", "Light drizzle": "Llovizna ligera", "Drizzle": "Llovizna", "Heavy drizzle": "Llovizna intensa", "Light rain": "Lluvia ligera", "Rain": "Lluvia", "Heavy rain": "Lluvia intensa", "Light showers": "Chubascos ligeros", "Showers": "Chubascos", "Heavy showers": "Chubascos fuertes", "Thunderstorms": "Tormentas", "Thunderstorms with hail": "Tormentas con granizo", "Severe thunderstorms": "Tormentas fuertes", "Favorable": "Favorable", "Moderate": "Moderada", "Unfavorable": "Desfavorable", "Elevated": "Elevado", "Low": "Bajo"}, "fr": {"📡 VHF / UHF TROPO": "📡 VHF / UHF TROPO", "Updated ": "Mis à jour ", "Radio blackout": "Black-out radio", "Precipitation": "Précipitations", "Weather and propagation conditions": "Météo et conditions de propagation", "Cloud cover": "Couverture nuageuse", "Estimated condition": "Condition estimée", "Solar data: NOAA SWPC. Values outside the update window are hidden so they are not presented as current.": "Données solaires : NOAA SWPC. Les valeurs hors de la fenêtre de mise à jour sont masquées pour ne pas paraître actuelles.", "Solar flux SFI": "Flux solaire SFI", "Location source: ": "Source de la position : ", "Sunrise": "Lever du soleil", "Local weather could not be obtained automatically. You can still allow browser location.": "Impossible d’obtenir automatiquement la météo locale. Vous pouvez toujours autoriser la localisation du navigateur.", "Tropospheric potential depends on local weather.": "Le potentiel troposphérique dépend de la météo locale.", "Dew point": "Point de rosée", "Potential ": "Potentiel ", "Pressure": "Pression", "Sunset": "Coucher du soleil", "AMATEUR RADIO": "RADIOAMATEUR", "Solar radiation": "Rayonnement solaire", "Wind gusts": "Rafales", "Geomagnetic storm": "Tempête géomagnétique", "Humidity": "Humidité", "Wind": "Vent", "Visibility": "Visibilité", "Kp index": "Indice Kp", "“Potential” does not mean a confirmed opening; it is an early atmospheric indication.": "« Potentiel » ne signifie pas une ouverture confirmée ; c’est une indication atmosphérique préliminaire.", "☀️ HF PROPAGATION": "☀️ PROPAGATION HF", "🌤️ LOCAL WEATHER": "🌤️ MÉTÉO LOCALE", " · approximate": " · approximative", "Current: ": "Actuel : ", "Variable conditions": "Conditions variables", "Stale data hidden": "Donnée ancienne masquée", "Unavailable": "Indisponible", "Locating...": "Localisation...", "Location unavailable": "Position indisponible", "Weather and propagation could not be loaded now.": "Impossible de charger la météo et la propagation pour le moment.", "Permission not granted": "Autorisation refusée", "Use more precise location": "Utiliser une position plus précise", "Use my location": "Utiliser ma position", "approximate": "approximative", "feels like ": "ressenti ", "Clear sky": "Ciel dégagé", "Mainly clear": "Plutôt dégagé", "Partly cloudy": "Partiellement nuageux", "Overcast": "Couvert", "Fog": "Brouillard", "Rime fog": "Brouillard givrant", "Light drizzle": "Bruine légère", "Drizzle": "Bruine", "Heavy drizzle": "Forte bruine", "Light rain": "Pluie faible", "Rain": "Pluie", "Heavy rain": "Forte pluie", "Light showers": "Averses faibles", "Showers": "Averses", "Heavy showers": "Fortes averses", "Thunderstorms": "Orages", "Thunderstorms with hail": "Orages avec grêle", "Severe thunderstorms": "Orages violents", "Favorable": "Favorable", "Moderate": "Modérée", "Unfavorable": "Défavorable", "Elevated": "Élevé", "Low": "Faible"}, "de": {"📡 VHF / UHF TROPO": "📡 VHF / UHF TROPO", "Updated ": "Aktualisiert ", "Radio blackout": "Funkausfall", "Precipitation": "Niederschlag", "Weather and propagation conditions": "Wetter und Ausbreitungsbedingungen", "Cloud cover": "Bewölkung", "Estimated condition": "Geschätzte Bedingung", "Solar data: NOAA SWPC. Values outside the update window are hidden so they are not presented as current.": "Sonnendaten: NOAA SWPC. Werte außerhalb des Aktualisierungsfensters werden ausgeblendet, damit sie nicht als aktuell erscheinen.", "Solar flux SFI": "Solarflux SFI", "Location source: ": "Standortquelle: ", "Sunrise": "Sonnenaufgang", "Local weather could not be obtained automatically. You can still allow browser location.": "Das lokale Wetter konnte nicht automatisch ermittelt werden. Sie können weiterhin den Browser-Standort freigeben.", "Tropospheric potential depends on local weather.": "Das troposphärische Potenzial hängt vom lokalen Wetter ab.", "Dew point": "Taupunkt", "Potential ": "Potenzial ", "Pressure": "Luftdruck", "Sunset": "Sonnenuntergang", "AMATEUR RADIO": "AMATEURFUNK", "Solar radiation": "Sonneneinstrahlung", "Wind gusts": "Böen", "Geomagnetic storm": "Geomagnetischer Sturm", "Humidity": "Luftfeuchtigkeit", "Wind": "Wind", "Visibility": "Sichtweite", "Kp index": "Kp-Index", "“Potential” does not mean a confirmed opening; it is an early atmospheric indication.": "„Potenzial“ bedeutet keine bestätigte Öffnung; es ist ein vorläufiger atmosphärischer Hinweis.", "☀️ HF PROPAGATION": "☀️ KW-AUSBREITUNG", "🌤️ LOCAL WEATHER": "🌤️ LOKALES WETTER", " · approximate": " · ungefähr", "Current: ": "Aktuell: ", "Variable conditions": "Wechselhafte Bedingungen", "Stale data hidden": "Veraltete Daten ausgeblendet", "Unavailable": "Nicht verfügbar", "Locating...": "Standort wird ermittelt...", "Location unavailable": "Standort nicht verfügbar", "Weather and propagation could not be loaded now.": "Wetter und Ausbreitung konnten gerade nicht geladen werden.", "Permission not granted": "Berechtigung nicht erteilt", "Use more precise location": "Genaueren Standort verwenden", "Use my location": "Meinen Standort verwenden", "approximate": "ungefähr", "feels like ": "gefühlt ", "Clear sky": "Klarer Himmel", "Mainly clear": "Überwiegend klar", "Partly cloudy": "Teilweise bewölkt", "Overcast": "Bedeckt", "Fog": "Nebel", "Rime fog": "Reifnebel", "Light drizzle": "Leichter Nieselregen", "Drizzle": "Nieselregen", "Heavy drizzle": "Starker Nieselregen", "Light rain": "Leichter Regen", "Rain": "Regen", "Heavy rain": "Starker Regen", "Light showers": "Leichte Schauer", "Showers": "Schauer", "Heavy showers": "Starke Schauer", "Thunderstorms": "Gewitter", "Thunderstorms with hail": "Gewitter mit Hagel", "Severe thunderstorms": "Schwere Gewitter", "Favorable": "Günstig", "Moderate": "Mäßig", "Unfavorable": "Ungünstig", "Elevated": "Erhöht", "Low": "Niedrig"}, "it": {"📡 VHF / UHF TROPO": "📡 VHF / UHF TROPO", "Updated ": "Aggiornato ", "Radio blackout": "Blackout radio", "Precipitation": "Precipitazioni", "Weather and propagation conditions": "Meteo e condizioni di propagazione", "Cloud cover": "Copertura nuvolosa", "Estimated condition": "Condizione stimata", "Solar data: NOAA SWPC. Values outside the update window are hidden so they are not presented as current.": "Dati solari: NOAA SWPC. I valori fuori dalla finestra di aggiornamento sono nascosti per non apparire attuali.", "Solar flux SFI": "Flusso solare SFI", "Location source: ": "Fonte della posizione: ", "Sunrise": "Alba", "Local weather could not be obtained automatically. You can still allow browser location.": "Impossibile ottenere automaticamente il meteo locale. Puoi comunque consentire la posizione del browser.", "Tropospheric potential depends on local weather.": "Il potenziale troposferico dipende dal meteo locale.", "Dew point": "Punto di rugiada", "Potential ": "Potenziale ", "Pressure": "Pressione", "Sunset": "Tramonto", "AMATEUR RADIO": "RADIOAMATORI", "Solar radiation": "Radiazione solare", "Wind gusts": "Raffiche", "Geomagnetic storm": "Tempesta geomagnetica", "Humidity": "Umidità", "Wind": "Vento", "Visibility": "Visibilità", "Kp index": "Indice Kp", "“Potential” does not mean a confirmed opening; it is an early atmospheric indication.": "«Potenziale» non significa apertura confermata; è un’indicazione atmosferica preliminare.", "☀️ HF PROPAGATION": "☀️ PROPAGAZIONE HF", "🌤️ LOCAL WEATHER": "🌤️ METEO LOCALE", " · approximate": " · approssimativa", "Current: ": "Attuale: ", "Variable conditions": "Condizioni variabili", "Stale data hidden": "Dato vecchio nascosto", "Unavailable": "Non disponibile", "Locating...": "Localizzazione...", "Location unavailable": "Posizione non disponibile", "Weather and propagation could not be loaded now.": "Impossibile caricare meteo e propagazione in questo momento.", "Permission not granted": "Permesso non concesso", "Use more precise location": "Usa una posizione più precisa", "Use my location": "Usa la mia posizione", "approximate": "approssimativa", "feels like ": "percepita ", "Clear sky": "Cielo sereno", "Mainly clear": "Prevalentemente sereno", "Partly cloudy": "Parzialmente nuvoloso", "Overcast": "Coperto", "Fog": "Nebbia", "Rime fog": "Nebbia con brina", "Light drizzle": "Pioviggine leggera", "Drizzle": "Pioviggine", "Heavy drizzle": "Pioviggine intensa", "Light rain": "Pioggia leggera", "Rain": "Pioggia", "Heavy rain": "Pioggia intensa", "Light showers": "Rovesci leggeri", "Showers": "Rovesci", "Heavy showers": "Rovesci forti", "Thunderstorms": "Temporali", "Thunderstorms with hail": "Temporali con grandine", "Severe thunderstorms": "Temporali forti", "Favorable": "Favorevole", "Moderate": "Moderata", "Unfavorable": "Sfavorevole", "Elevated": "Elevato", "Low": "Basso"}};
  const tr=(pt,en)=>isPt?pt:((T[lang2]&&T[lang2][en])||en);
  const extraTranslations={
    "es":{"Weather:":"Clima:","Location:":"Ubicación:","Postal code:":"Código postal:","Local weather":"Clima local","Weather unavailable":"Clima no disponible","Approximate location":"Ubicación aproximada","City or postal code":"Ciudad o código postal","Enter at least 2 characters":"Introduzca al menos 2 caracteres","Change location":"Cambiar ubicación","Search city or postal code":"Buscar ciudad o código postal","Search":"Buscar","Searching...":"Buscando...","Choose a location":"Elija una ubicación","No locations found":"No se encontraron ubicaciones","Location search unavailable":"Búsqueda de ubicación no disponible","Weather data by Open-Meteo.com":"Datos meteorológicos de Open-Meteo.com","Use my location":"Usar mi ubicación","Use more precise location":"Usar ubicación más precisa","Selected location":"Ubicación seleccionada"}, 
    "fr":{"Weather:":"Météo :","Location:":"Lieu :","Postal code:":"Code postal :","Local weather":"Météo locale","Weather unavailable":"Météo indisponible","Approximate location":"Position approximative","City or postal code":"Ville ou code postal","Enter at least 2 characters":"Saisissez au moins 2 caractères","Change location":"Changer de lieu","Search city or postal code":"Rechercher une ville ou un code postal","Search":"Rechercher","Searching...":"Recherche...","Choose a location":"Choisissez un lieu","No locations found":"Aucun lieu trouvé","Location search unavailable":"Recherche de lieu indisponible","Weather data by Open-Meteo.com":"Données météo par Open-Meteo.com","Use my location":"Utiliser ma position","Use more precise location":"Utiliser une position plus précise","Selected location":"Lieu sélectionné"}, 
    "de":{"Weather:":"Wetter:","Location:":"Standort:","Postal code:":"Postleitzahl:","Local weather":"Lokales Wetter","Weather unavailable":"Wetter nicht verfügbar","Approximate location":"Ungefährer Standort","City or postal code":"Stadt oder Postleitzahl","Enter at least 2 characters":"Mindestens 2 Zeichen eingeben","Change location":"Standort ändern","Search city or postal code":"Stadt oder Postleitzahl suchen","Search":"Suchen","Searching...":"Suche...","Choose a location":"Standort auswählen","No locations found":"Keine Standorte gefunden","Location search unavailable":"Standortsuche nicht verfügbar","Weather data by Open-Meteo.com":"Wetterdaten von Open-Meteo.com","Use my location":"Meinen Standort verwenden","Use more precise location":"Genaueren Standort verwenden","Selected location":"Ausgewählter Standort"}, 
    "it":{"Weather:":"Meteo:","Location:":"Località:","Postal code:":"Codice postale:","Local weather":"Meteo locale","Weather unavailable":"Meteo non disponibile","Approximate location":"Posizione approssimativa","City or postal code":"Città o codice postale","Enter at least 2 characters":"Inserisci almeno 2 caratteri","Change location":"Cambia località","Search city or postal code":"Cerca città o codice postale","Search":"Cerca","Searching...":"Ricerca...","Choose a location":"Scegli una località","No locations found":"Nessuna località trovata","Location search unavailable":"Ricerca località non disponibile","Weather data by Open-Meteo.com":"Dati meteo da Open-Meteo.com","Use my location":"Usa la mia posizione","Use more precise location":"Usa una posizione più precisa","Selected location":"Località selezionata"}
  };
  Object.keys(extraTranslations).forEach(k=>{if(T[k])Object.assign(T[k],extraTranslations[k]);});

  const num=(v,d=0)=>Number.isFinite(Number(v))?Number(v).toFixed(d):'—';
  const compass=deg=>Number.isFinite(Number(deg))?(isPt?['N','NE','L','SE','S','SO','O','NO']:['N','NE','E','SE','S','SW','W','NW'])[Math.round(Number(deg)/45)%8]:'—';
  const weatherLabel=code=>{const v=(!isPt?{0:'Clear sky',1:'Mainly clear',2:'Partly cloudy',3:'Overcast',45:'Fog',48:'Rime fog',51:'Light drizzle',53:'Drizzle',55:'Heavy drizzle',61:'Light rain',63:'Rain',65:'Heavy rain',80:'Light showers',81:'Showers',82:'Heavy showers',95:'Thunderstorms',96:'Thunderstorms with hail',99:'Severe thunderstorms'}:{0:'Céu limpo',1:'Predominantemente limpo',2:'Parcialmente nublado',3:'Nublado',45:'Neblina',48:'Neblina com geada',51:'Garoa fraca',53:'Garoa',55:'Garoa forte',61:'Chuva fraca',63:'Chuva',65:'Chuva forte',80:'Pancadas fracas',81:'Pancadas',82:'Pancadas fortes',95:'Trovoadas',96:'Trovoadas com granizo',99:'Trovoadas fortes'})[code];return v?(isPt?v:tr(v,v)):tr('Condição variável','Variable conditions')};
  const weatherIcon=code=>code===0?'☀️':code<=2?'🌤️':code===3?'☁️':code<60?'🌫️':code<70?'🌧️':code<90?'🌦️':'⛈️';
  const cls=level=>['favoravel','elevado','boa'].includes(level)?'hamwx-good':['moderada','moderado'].includes(level)?'hamwx-warn':['desfavoravel','baixo'].includes(level)?'hamwx-bad':'hamwx-neutral';
  const label=s=>{const v=(!isPt?{favoravel:'Favorable',moderada:'Moderate',desfavoravel:'Unfavorable',elevado:'Elevated',moderado:'Moderate',baixo:'Low',indisponivel:'Unavailable'}:{favoravel:'Favorável',moderada:'Moderada',desfavoravel:'Desfavorável',elevado:'Elevado',moderado:'Moderado',baixo:'Baixo',indisponivel:'Indisponível'})[s];return v?(isPt?v:tr(v,v)):(s||tr('Indisponível','Unavailable'))};
  const temperature=v=>{const n=Number(v);return Number.isFinite(n)?(us?(n*9/5+32).toFixed(0):n.toFixed(0))+'°'+(us?'F':'C'):'—'};
  const wind=v=>{const n=Number(v);return Number.isFinite(n)?(us?(n*0.621371).toFixed(1)+' mph':n.toFixed(1)+' km/h'):'—'};
  const distance=v=>{const n=Number(v);return Number.isFinite(n)?(us?(n*0.621371).toFixed(1)+' mi':n.toFixed(1)+' km'):'—'};
  const pressure=v=>{const n=Number(v);return Number.isFinite(n)?(us?(n*0.029529983).toFixed(2)+' inHg':n.toFixed(0)+' hPa'):'—'};
  const time=iso=>{try{return iso?new Date(iso).toLocaleTimeString(locale,{hour:'2-digit',minute:'2-digit'}):'—'}catch{return'—'}};
  const dateTime=iso=>{try{return iso?new Date(iso).toLocaleString(locale,{day:'2-digit',month:'2-digit',hour:'2-digit',minute:'2-digit'}):'—'}catch{return'—'}};

  function render(data){
    const w=data.weather,l=data.location;
    const latitude=Number(l?.latitude),longitude=Number(l?.longitude);
    const isGeocoded=l?.source==='geocoding';
    const viewerLocation=l&& !isGeocoded && Number.isFinite(latitude)&&Number.isFinite(longitude)&&Math.abs(latitude)<=90&&Math.abs(longitude)<=180
      ?{available:true,latitude,longitude,city:String(l.city||''),region:String(l.region||''),approximate:Boolean(l.approximate)}
      :{available:false};
    window.dispatchEvent(new CustomEvent('xlx026:viewer-location',{detail:viewerLocation}));
    const place=[l?.city,l?.region,l?.country,l?.postal_code?('CEP '+l.postal_code):''].filter((v,i,a)=>v&&a.indexOf(v)===i).join(' · ');
    const loc=place+(l?.approximate?' · '+tr('aproximada','approximate'):'');
    root.innerHTML=`<section class="hamwx-card hamwx-local-card" aria-label="${tr('Clima local','Local weather')}">
      <div class="hamwx-local-main">
        <div class="hamwx-local-icon" aria-hidden="true">${w?weatherIcon(w.weather_code):'🌤️'}</div>
        <div class="hamwx-local-reading">
          <div class="hamwx-temp">${w?temperature(w.temperature):'—'}</div>
          <div class="hamwx-condition">${w?esc(weatherLabel(w.weather_code))+' · '+tr('sensação ','feels like ')+temperature(w.apparent_temperature):tr('Clima indisponível','Weather unavailable')}</div>
          <div class="hamwx-location-name">${esc(loc||tr('Localização aproximada','Approximate location'))}</div>
        </div>
        <div class="hamwx-local-actions">
          <div class="hamwx-action-buttons">
            <button class="hamwx-location-btn" id="hamWxLocate" type="button">${l?tr('Usar localização mais precisa','Use more precise location'):tr('Usar minha localização','Use my location')}</button>
            <button class="hamwx-search-toggle" id="hamWxSearchToggle" type="button" aria-expanded="false">${tr('Alterar local','Change location')}</button>
          </div>
          <span class="hamwx-updated">${w?tr('Atualizado ','Updated ')+esc(time(w.updated_at)):' '}</span>
        </div>
      </div>
      ${w?`<div class="hamwx-local-details">
        <div class="hamwx-item"><span>${tr("Umidade","Humidity")}</span><strong>${num(w.humidity)}%</strong></div>
        <div class="hamwx-item"><span>${tr("Pressão","Pressure")}</span><strong>${pressure(w.pressure)}</strong></div>
        <div class="hamwx-item"><span>${tr("Vento","Wind")}</span><strong>${wind(w.wind_speed)} ${compass(w.wind_direction)}</strong></div>
        <div class="hamwx-item"><span>${tr("Rajadas","Wind gusts")}</span><strong>${wind(w.wind_gust)}</strong></div>
        <div class="hamwx-item"><span>${tr("Chuva","Precipitation")}</span><strong>${num(w.precipitation_probability)}%</strong></div>
        <div class="hamwx-item"><span>${tr("Visibilidade","Visibility")}</span><strong>${distance(w.visibility_km)}</strong></div>
      </div>`:''}
      <form class="hamwx-search" id="hamWxSearchForm" hidden>
        <label class="hamwx-search-label" for="hamWxSearchInput">${tr('Buscar cidade ou CEP','Search city or postal code')}</label>
        <div class="hamwx-search-row"><input id="hamWxSearchInput" name="search" type="search" maxlength="100" minlength="2" autocomplete="off" placeholder="${tr('Cidade ou CEP','City or postal code')}" required><button type="submit">${tr('Buscar','Search')}</button></div>
        <div class="hamwx-search-results" id="hamWxSearchResults" aria-live="polite"></div>
      </form>
      <div class="hamwx-note">${tr('Clima:','Weather:')} <a href="https://open-meteo.com/" target="_blank" rel="noopener noreferrer">Open-Meteo</a> · ${tr('Localização:','Location:')} <a href="https://www.geonames.org/" target="_blank" rel="noopener noreferrer">GeoNames</a>${l?.postal_code?' · '+tr('CEP:','Postal code:')+' <a href="https://viacep.com.br/" target="_blank" rel="noopener noreferrer">ViaCEP</a>':''}</div>
    </section>`;
    document.getElementById('hamWxLocate')?.addEventListener('click',preciseLocation);
    document.getElementById('hamWxSearchForm')?.addEventListener('submit',searchLocation);
    document.getElementById('hamWxSearchToggle')?.addEventListener('click',()=>{
      const form=document.getElementById('hamWxSearchForm');
      const toggle=document.getElementById('hamWxSearchToggle');
      if(!form||!toggle)return;
      form.hidden=!form.hidden;
      toggle.setAttribute('aria-expanded',String(!form.hidden));
      if(!form.hidden)document.getElementById('hamWxSearchInput')?.focus();
    });
  }

  function renderSearchResults(locations,message){
    const box=document.getElementById('hamWxSearchResults');
    const form=document.getElementById('hamWxSearchForm');
    const toggle=document.getElementById('hamWxSearchToggle');
    if(form)form.hidden=false;
    if(toggle)toggle.setAttribute('aria-expanded','true');
    if(!box)return;
    if(message){box.textContent=message;return;}
    if(!Array.isArray(locations)||!locations.length){box.textContent=tr('Nenhum local encontrado','No locations found');return;}
    box.innerHTML='<p class="hamwx-search-hint">'+esc(tr('Escolha o local correto','Choose a location'))+'</p>'+locations.map((x,i)=>{
      const label=[x.postal_code?('CEP '+x.postal_code):'',x.neighborhood,x.name,x.admin1,x.country].filter((v,i,a)=>v&&a.indexOf(v)===i).join(' · ');
      return '<button type="button" class="hamwx-search-result" data-index="'+i+'">'+esc(label)+'</button>';
    }).join('');
    box.querySelectorAll('.hamwx-search-result').forEach((button,i)=>{
      button.addEventListener('click',()=>{
        const x=locations[i];
        const params='?lat='+encodeURIComponent(x.latitude)+'&lon='+encodeURIComponent(x.longitude)
          +'&city='+encodeURIComponent(x.name)+'&region='+encodeURIComponent(x.admin1||'')
          +'&country='+encodeURIComponent(x.country||'')+'&postal_code='+encodeURIComponent(x.postal_code||'')+'&neighborhood='+encodeURIComponent(x.neighborhood||'')+'&source=geocoding';
        load(params);
      });
    });
  }

  async function searchLocation(event){
    event.preventDefault();
    const input=document.getElementById('hamWxSearchInput');
    const box=document.getElementById('hamWxSearchResults');
    const query=String(input?.value||'').trim();
    if(query.length<2){renderSearchResults([],tr('Digite pelo menos 2 caracteres','Enter at least 2 characters'));return;}
    if(box)box.textContent=tr('Buscando...','Searching...');
    try{
      const response=await fetch('api/ham-weather.php?search='+encodeURIComponent(query),{cache:'no-store',credentials:'same-origin'});
      if(!response.ok)throw new Error('HTTP '+response.status);
      const data=await response.json();
      renderSearchResults(data.locations||[]);
    }catch(error){
      renderSearchResults([],tr('Busca de localização indisponível','Location search unavailable'));
    }
  }

  async function load(params=''){
    try{
      const sep=params?'&':'?';
      const r=await fetch(`api/ham-weather.php${params}${sep}_=${Date.now()}`,{cache:'no-store',credentials:'same-origin'});
      if(!r.ok) throw new Error(`HTTP ${r.status}`);
      const d=await r.json();
      if(Array.isArray(d.locations)){renderSearchResults(d.locations);return;}
      render(d);
    }catch(e){
      render({weather:null,location:null});
    }
  }

  function preciseLocation(){
    if(!navigator.geolocation)return;
    const btn=document.getElementById('hamWxLocate');
    if(btn){btn.disabled=true;btn.textContent=tr('Localizando...','Locating...')}
    navigator.geolocation.getCurrentPosition(
      p=>load(`?lat=${encodeURIComponent(p.coords.latitude)}&lon=${encodeURIComponent(p.coords.longitude)}`),
      ()=>{if(btn){btn.disabled=false;btn.textContent=tr('Permissão não concedida','Permission not granted')}},
      {enableHighAccuracy:false,timeout:10000,maximumAge:600000}
    );
  }
/*
   * XLXMODERN_HAMWX_LAZY_V1
   *
   * Clima e propagação deixam de disputar recursos
   * com o monitor durante o carregamento inicial.
   */

  let initialLoadStarted = false;

  function startInitialWeatherLoad() {

    if (initialLoadStarted) return;

    initialLoadStarted = true;
    load();
  }

  if ('IntersectionObserver' in window) {

    const weatherObserver =
      new IntersectionObserver(
        function (entries) {

          const visible =
            entries.some(
              function (entry) {
                return entry.isIntersecting;
              }
            );

          if (!visible) return;

          weatherObserver.disconnect();
          startInitialWeatherLoad();
        },
        {
          rootMargin: '500px 0px'
        }
      );

    weatherObserver.observe(root);

    /*
     * Fallback:
     * mesmo sem rolar a página, carrega depois.
     */
    window.setTimeout(
      startInitialWeatherLoad,
      4000
    );

  } else {

    window.setTimeout(
      startInitialWeatherLoad,
      1000
    );
  }

})();
