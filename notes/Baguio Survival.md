# Baguio Survival

Status: pinag-uusapan pa ang design. Wala pang ginagawang code.

## Idea (galing sa may-ari ng game)

- Isang island na katamtaman ang laki, kasya ang 50 players
- Solo o team up
- **High ground** (hills, bundok): malakas ang hangin at ulan, walang baha
- **Low ground**: mahina ang hangin, malakas ang ulan, binabaha
- May resources sa island: puno, at iron na pwedeng gawing pako
- Ginagamit ang resources sa paggawa ng bahay
- **Siren**: kasama na sa simula, nag-a-announce kung nandyan na ang bagyo
- Kapag na-survive ang bagyo, kikita ng pera na pambili ng gamit
- **Phone**: mabibili, dito makikita ang forecast ng paparating o namumuong bagyo

## Phases

Isa-isang paplanuhin. Hindi lilipat sa susunod hangga't hindi pa okay ang kasalukuyan.

- [x] **Phase 1: Pagsali** - lobby, queue na 10 / 20 / 30 / 40 players, team, countdown *(tapos na ang usapan, pwede pang baguhin)*
- [x] **Phase 2: Island** - laki, high at low ground, itsura, saan mag-spawn, mga kondisyon *(tapos na ang usapan, pwede pang baguhin)*
- [x] **Phase 3: Resources** - puno, bato, iron, pako, gamit sa pagkuha, inventory *(tapos na ang usapan, pwede pang baguhin)*
- [x] **Phase 4: Pagtatayo** - mga parte ng bahay, materyales, tibay, pag-repair, kanino ang bahay *(tapos na ang usapan, pwede pang baguhin)*
- [x] **Phase 5: Bagyo** - siren, Signal No. 1-5, hangin, ulan, baha, landslide, sira sa bahay *(tapos na ang usapan, pwede pang baguhin)*
- [x] **Phase 6: Survival at dulo ng match** - health, pagkamatay, araw at gabi, hypothermia, kailan tapos, sino ang panalo *(tapos na ang usapan, pwede pang baguhin)*
- [x] **Phase 7: Pera, shop, at classes** - kita, presyo, phone at forecast, player classes, ano ang naka-save *(tapos na ang usapan, pwede pang baguhin)*
- [ ] **Phase 8: Polish at launch** - tunog, tutorial, mobile controls, lag test, publish *(dito na tayo)*

## Phase 1: Pagsali

Galing sa may-ari:

- May queue na 10, 20, 30, at 40 players
- Hanggang 300 days ang isang match
- Sa huling linggo ng 300 days, darating ang 2 pinakamalakas na bagyo. Kapag na-survive, tapos ang match

Proposal ni Claude (hindi pa approved):

- Papasok muna sa lobby, tapos pipili ng queue pad: 10, 20, 30, o 40
- Magsisimula agad kapag puno. Kung hindi mapuno, may countdown kapag kalahati na ang laman
- Ang team (hanggang 5) ay sabay sa queue at laging nasa iisang match
- Bawat match ay may sariling bagong island. Mananatili ang bahay sa buong match, mawawala pagkatapos
- Hindi pwedeng sumali sa kalagitnaan. Ang umalis o na-disconnect ay makakabalik hangga't tuloy ang match, at nandoon pa ang bahay at gamit
- Kapag umalis ang lahat, tapos na ang match
- Sa lobby pipili ng class bago pumila. Hindi na mapapalitan sa gitna ng match
- Babalik sa lobby pagkatapos ng match

Kailangan pang pagdesisyunan:

- [x] Kailan matatapos ang match: Day 300, pagkatapos ng 2 pinakamalakas na bagyo
- [x] Gaano katagal sa totoong oras ang 300 days: mga 2 oras
- 40 muna ang pinakamarami (assumption ni Claude, hindi pa sinasagot kung may 50 pa rin)

### Timeline ng 300 days (proposal ni Claude, hindi pa approved)

- Day 1-30: walang bagyo, kuha ng resources at gawa ng unang bahay
- Day 30-290: 8 bagyo, mga isa kada 30 days, palakas nang palakas (Signal No. 1 hanggang 4)
- Day 294-295: unang Signal No. 5
- Day 296-298: maikling pahinga para mag-repair
- Day 299-300: ikalawang Signal No. 5
- Lahat ng buhay sa dulo ng Day 300 ay panalo

Oras (kabuuan: mga 2 oras):

- Kalmadong araw: mga 17 segundo bawat isa, kaya mga 8 minuto ang paghahanda bago ang bawat bagyo
- Bagyo: mga 4 minuto bawat isa
- Day 296-298: pinabagal, mga 3 minuto lahat
- Ang bilang ng araw ay parang kalendaryo. Hiwalay at mas mabagal ang araw at gabi sa langit

Para sa Phase 6: dahil 2 oras ang match, ano ang mangyayari sa maagang namatay?

## Phase 2: Island

Galing sa may-ari: isang island na katamtaman ang laki, may low ground at high ground. Sa taas ay malakas ang hangin at ulan pero walang baha. Sa baba ay mahina ang hangin, malakas ang ulan, at may baha.

Proposal ni Claude (hindi pa approved):

- Laki: mga 1,600 x 1,600 studs, mga 1 minuto at 40 segundo kung lalakarin nang diretso
- Low ground (mga kalahati): dalampasigan, kapatagan, ilog. Maraming kahoy at pagkain, patag kaya madaling magtayo
- Hills: pine trees at bato. Malakas ang hangin, walang baha
- Bundok: iron, fog, at pinakamalakas na hangin. Matarik kaya mahirap magtayo
- Walang lugar na ligtas sa lahat. Kailangang lumipat-lipat para makumpleto ang resources
- Spawn: iba-ibang lugar sa dalampasigan, magkakasama ang team
- Iisang island sa lahat ng queue. Mas maraming resources kapag mas maraming players, at iba-iba ang pwesto nila bawat match

- Mga lugar: pine forest, rice terraces, strawberry field, ilog at talon, kweba na may iron, lumang view deck, ilang maliit na guho

Desisyon:

- [x] Itsura: natural na island na may Baguio feel

## Phase 3: Resources

Galing sa may-ari: may puno, at iron na pwedeng gawing pako, para makagawa ng bahay.

Proposal ni Claude (hindi pa approved):

- Kahoy: galing sa puno, kahit saan pero pinakamarami sa pine forest
- Bato: galing sa hills
- Iron: galing sa bundok. Tinutunaw para maging pako o yero
- Kogon: damo sa baba, pang-bubong sa simula
- Pagkain: strawberry, kamote, isda
- Gamit: simpleng palakol sa simula, tapos stone at iron na palakol at piko
- Limitado ang dala. May storage box sa bahay para sa sobra
- Tumutubo ulit ang puno at halaman, mas matagal ang iron

Desisyon:

- [x] May simpleng gutom: isang hunger bar na dahan-dahang bumababa

## Phase 4: Pagtatayo

Galing sa may-ari: ginagawang bahay ang resources. Pwedeng solo o team.

Proposal ni Claude (hindi pa approved):

- Paisa-isang piraso ang pagtatayo, kusang dumidikit sa isa't isa
- Mga piraso: poste, sahig, pader, bintana, pinto, hagdan, bubong
- Tibay: kahoy, kahoy na may pako, bato. Bubong: kogon, tapos yero
- Bumabagsak ang piraso kapag nawala ang sumusuporta rito
- Martilyo ang pang-repair at pang-upgrade, gamit ang resources
- Poste ang nag-aangat ng bahay sa baha, pero mas tinatamaan ng hangin ang mataas na bahay
- Ang buong team ay pwedeng magtayo at mag-repair sa iisang bahay
- Limit na mga 150 piraso kada player para hindi mag-lag

Desisyon:

- [x] Ligtas ang bahay sa ibang players: bawal manira at bawal magnakaw. Bagyo lang ang kalaban

## Phase 5: Bagyo

Galing sa may-ari: siren ang nag-a-announce ng bagyo. Sa taas ay malakas ang hangin at ulan, walang baha. Sa baba ay mahina ang hangin, malakas ang ulan, may baha. Sa huling linggo, 2 pinakamalakas na bagyo. Ang lalim ng baha ay depende sa tagal ng ulan: kahit Signal 1, pwedeng umabot sa dibdib kapag matagal ang ulan. Ganoon din sa ibang Signal.

Proposal ni Claude (hindi pa approved):

- Takbo ng bagyo: siren 1 minuto bago dumating, bagyo, tapos dahan-dahang bababa ang baha
- Dalawang bagay ang bawat bagyo: Signal (lakas ng hangin) at tagal ng ulan (lalim ng baha)
- Tagal ng ulan: maikli mga 2 minuto, normal mga 4, matagal mga 6. Average na 4 minuto para mga 2 oras pa rin ang match
- Tumataas ang baha habang umuulan. Mas mabilis tumaas kapag mas mataas ang Signal

Hangin sa taas:

- Signal 1: natatanggal ang kogon
- Signal 2: nasisira ang kahoy
- Signal 3: bumabagsak ang kahoy
- Signal 4: bato o kahoy na may pako lang ang tumatagal
- Signal 5: pati bato nasisira, kaya kailangang mag-repair habang bumabagyo

Baha sa baba:

| Signal | Maikling ulan | Normal | Matagal na ulan |
| --- | --- | --- | --- |
| 1 | Bukung-bukong | Tuhod | Dibdib |
| 2 | Tuhod | Baywang | Dibdib |
| 3 | Tuhod | Dibdib | Lampas-tao |
| 4 | Baywang | Lampas-tao | Bubong ng mababang bahay |
| 5 | Dibdib | Lampas-tao | Bubong ng mababang bahay |

Iba pa:

- Siren: sasabihin lang na may paparating. Phone: ipapakita ang Signal at inaasahang tagal ng ulan
- 8 bagyo bago ang huling linggo: tig-dalawa ang Signal 1, 2, 3, at 4
- Signal 5 lang: may mata ng bagyo, mga 30 segundong tahimik, tapos babalik ang hangin mula sa kabilang direksyon
- Ang nasa labas ay natutulak ng hangin sa taas at inaanod ng baha sa baba
- Napupuno ng tubig ang kweba kapag may bagyo, para hindi ito maging libreng taguan

Desisyon:

- [x] May landslide sa bundok kapag matagal ang ulan, kahit anong Signal. Sa mga may markang matarik na lugar lang

## Phase 6: Survival at dulo ng match

Galing sa may-ari: ang goal ay ma-survive ang 2 pinakamalakas na bagyo sa huling linggo ng 300 days. May araw at gabi. Kapag matagal nakababad sa baha, unti-unting nababawasan ang health dahil sa hypothermia (lamig).

Proposal ni Claude (hindi pa approved):

- Dalawang bar: health at gutom. Lalabas lang ang ikatlong bar (init ng katawan) kapag nilalamig ka
- Hypothermia: kapag hanggang tuhod pataas ang tubig, bumababa ang init ng katawan. Mga 30 segundo bago maubos, tapos unti-unting bawas sa health (mga 3 minuto bago maubos ang puno)
- Pampainit: umalis sa tubig, pumasok sa bahay, siga o kalan na gamit ang kahoy, mainit na pagkain
- Mas mabilis lamigin sa gabi at sa bundok. Mas matagal bago lamigin ang Mangingisda
- Araw at gabi: mga 6 minutong araw at 4 minutong gabi sa langit. Hiwalay ito sa bilang ng 300 days
- Sa gabi: madilim, kailangan ng sulo o siga. Pwedeng tumama ang bagyo sa gabi
- Nakakabawas ng health: pagkalunod, malakas na hangin sa labas, bumabagsak na bahay, landslide, pagkahulog, hypothermia, at gutom kapag ubos na ang bar
- Bumabalik ang health kapag busog at nasa loob ng bahay, o ginamot ng Medic
- Kapag naubos ang health, tumba muna nang 30 segundo. Pwedeng itayo ng kahit sinong player
- Kapag namatay: babalik pagkatapos ng bagyo, mawawala ang dala at ang kita sa bagyong iyon. Nandoon pa ang bahay at storage
- Sa huling linggo, wala nang balikan
- Panalo ang lahat ng buhay sa dulo ng Day 300. Kapag wala nang natirang player, tapos agad ang match
- Ang natanggal ay pwedeng manood o bumalik sa lobby, at makukuha pa rin ang kinita

Desisyon:

- [x] 3 buhay bawat player sa isang match

## Phase 7: Pera at shop

Galing sa may-ari: kikita ng pera kapag na-survive ang bagyo, pambili ng gamit. Libre ang siren. Sa phone makikita ang forecast ng paparating at namumuong bagyo.

Proposal ni Claude (hindi pa approved, panimulang numero lang):

- Kita kada bagyo: Signal 1 = 100, 2 = 200, 3 = 350, 4 = 500, 5 = 1,000. Dagdag na kalahati kapag matagal ang ulan
- Bonus sa panalo: 2,000. Mga 6,300 o higit pa ang buong panalo
- Sari-sari store sa island ang bilihan. Sarado kapag bumabagyo
- Phone 150, flashlight 50, medkit 100, kapote 150 (mas matagal bago lamigin), salbabida 200 (hindi agad inaanod)
- Phone: "may namumuo" mga 25 days bago, tapos Signal at tagal ng ulan mga 10 days bago
- Ang matitirang pera pagkatapos ng match ay naka-save sa lobby, pambili ng class
- Class: 3,000 hanggang 6,000, o Robux. Permanente

Desisyon:

- [x] Ang phone at ibang gamit ay bibilhin ulit bawat match, gamit ang perang kinita sa match na iyon. Class lang ang permanente

### Player classes

Galing sa may-ari: may mga class na mabibili. Mas malaki ang tsansang maka-survive, pero mahirap pa rin.

Proposal ni Claude (hindi pa approved):

- Survivor (libre): balanse, walang bonus
- Karpintero: mas kaunting materyales sa pagtatayo, mas mabilis mag-repair
- Minero: mas maraming bato at iron
- Mangingisda: mas mabilis lumangoy, mas matagal huminga sa baha
- Mountaineer: mas mabilis umakyat, hindi agad natutulak ng hangin
- Medic: nakakagamot ng teammates
- Weather Watcher: mas maagang nakikita ang forecast
- Maliit lang ang bonus (mga 15-20%). Walang class na ligtas sa Signal No. 5

Desisyon:

- [x] Pera sa game o Robux ang pambili ng class. Lahat ng class ay makukuha rin nang libre sa paglalaro

## Phase 8: Polish at launch

Proposal ni Claude (hindi pa approved):

- Private match: pwedeng magsimula agad ang solo o isang team kahit walang ibang pumipila (dagdag sa Phase 1)
- Sa launch, 10 at 20 na queue muna ang bukas. Bubuksan ang 30 at 40 kapag marami nang players
- Tutorial: maiikling tip sa Day 1-30, habang wala pang bagyo
- Mobile: malalaking button, at mas magaan na ulan at fog sa mahihinang phone
- Tunog: siren, ulan, hangin, kulog, pagkasira ng bahay
- Test: ilang kaibigan muna, tapos 10 players, tapos 40 bago i-launch

Kailangan pang pagdesisyunan:

- [ ] Ano ang unang gagawin: maliit na version na pwede nang laruin, o sunod-sunod ang phases mula lobby?

## Proposal ni Claude para sa unang version (hindi pa approved)

- Baybayin at kapatagan sa baba, burol at bundok sa taas. Tumutubo ulit ang resources
- Pagtatayo: sahig, pader, bubong, pinto, poste. Mas matibay ang bato kaysa kahoy
- Mga 4 minuto kada bagyo, Signal No. 1 hanggang 5 (tingnan ang timeline sa Phase 1)
- Sa taas: nasisira ang mahinang bahay at natutulak ang nasa labas
- Sa baba: tumataas ang baha, kaya kailangan ng poste o mataas na sahig
- Siren: rinig ng lahat, 1 minuto bago ang bagyo
- Phone: mas maagang makikita ang oras at Signal ng susunod na bagyo
- Mas malakas na bagyo, mas malaking kita. Kapag namatay, walang kita sa bagyong iyon
- Naka-save ang pera at biniling gamit kahit umalis sa game
- Team: hanggang 5 players. Hindi masisira ng iba ang bahay mo

## Suggestions para sa susunod na version

- Sandbag, flashlight, at generator dahil may brownout
- Evacuation center para sa mga baguhan
- Bangka at pag-rescue ng ibang players para sa dagdag na pera

## Notes

- 
