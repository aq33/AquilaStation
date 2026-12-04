import { resolveAsset } from '../assets';
import { useBackend, useLocalState } from '../backend';
import {
  Box,
  Image,
  LabeledList,
  ProgressBar,
  Section,
  Stack,
  Tabs,
} from '../components';
import { Window } from '../layouts';
import { AntagInfoHeader } from './common/AntagInfoHeader';
import { Objective, ObjectivesSection } from './common/ObjectiveSection';

type Ritual = {
  name: string;
  desc: string;
  progress: number;
  required: number;
  reward: number;
};

type Info = {
  objectives: Objective[];
  power?: number;
  power_max?: number;
  cultists?: number;
  cultist_cap?: number;
  prisoners?: number;
  personal_rituals?: Ritual[];
  shared_rituals?: Ritual[];
};

const RitualList = (props: { rituals: Ritual[] }) => {
  const { rituals } = props;
  if (!rituals.length) {
    return <Box color="label">Brak rytuałów.</Box>;
  }
  return (
    <LabeledList>
      {rituals.map((ritual) => (
        <LabeledList.Item
          key={ritual.name}
          label={ritual.name}
          buttons={
            <Box inline color="red">
              +{ritual.reward}%
            </Box>
          }
        >
          {ritual.desc} ({ritual.progress}/{ritual.required})
        </LabeledList.Item>
      ))}
    </LabeledList>
  );
};

const RitualsSection = (_props) => {
  const { data } = useBackend<Info>();
  const {
    power = 0,
    power_max = 100,
    cultists = 0,
    cultist_cap = 0,
    prisoners = 0,
    personal_rituals = [],
    shared_rituals = [],
  } = data;
  return (
    <Section title="Moc kultu">
      <ProgressBar
        value={power}
        minValue={0}
        maxValue={power_max}
        color={power >= power_max ? 'red' : 'bad'}
      >
        {power}%
      </ProgressBar>
      <Box mt={1}>
        Kultyści: {cultists}/{cultist_cap}. Więźniowie: {prisoners}.
      </Box>
      <Box mt={1} color="label">
        Każdy ukończony rytuał dodaje moc i losuje następny. Przy pełnej mocy
        możecie przyzwać Nar&apos;Sie runą, na której stanie 3 kultystów. Gdy
        kult jest pełny, runa Ofiary skuwa ofiarę zamiast ją nawracać.
      </Box>
      <Section title="Twoje rytuały">
        <RitualList rituals={personal_rituals} />
      </Section>
      <Section title="Rytuały kultu">
        <RitualList rituals={shared_rituals} />
      </Section>
    </Section>
  );
};

const StructureAltar = (_props) => {
  return (
    <Box>
      <Image
        src={resolveAsset('cult-altar.gif')}
        width="48px"
        style={{
          imageRendering: 'pixelated',
          float: 'left',
        }}
      />
      <Box inline textColor="red">
        Ołtarz
      </Box>{' '}
      to zakrwawiony ołtarz poświęcony{' '}
      <Box inline textColor="#aa1c1c">
        <b>Nar&apos;Sie</b>
      </Box>
      . Może wytworzyć 3 różne przedmioty:
      <br />
      <Box inline textColor="red">
        <b>Pradawna osełka</b>
      </Box>
      : zakrwawiona osełka do ostrzenia ostrzy.
      <br />
      <Box inline textColor="red">
        <b>Powłoka konstruktu</b>
      </Box>
      : pusta powłoka, która staje się konstruktem, gdy umieści się w niej
      kamień duszy.
      <br />
      <Box inline textColor="red">
        <b>Flaszka nieświętej wody</b>
      </Box>
      : mroczna flaszka z nieświętą wodą, która leczy wiernych i pali żyły
      heretyków.
    </Box>
  );
};

const StructureArchives = (_props) => {
  return (
    <Box>
      <Image
        src={resolveAsset('cult-archives.gif')}
        width="48px"
        style={{
          imageRendering: 'pixelated',
          float: 'left',
        }}
      />
      <Box inline textColor="red">
        Archiwum
      </Box>{' '}
      to biurko zawalone pradawnymi rękopisami wielkiej{' '}
      <Box inline textColor="#aa1c1c">
        <b>Nar&apos;Sie</b>
      </Box>
      . Może wytworzyć 3 różne przedmioty:
      <br />
      <Box inline textColor="red">
        <b>Opaska fanatyka</b>
      </Box>
      : opaska na oczy, która wbrew pozorom pozwala wiernemu widzieć w
      ciemności.
      <br />
      <Box inline textColor="red">
        <b>Klątwa promu</b>
      </Box>
      : tajemnicza kula, która po roztrzaskaniu opóźnia prom ewakuacyjny.{' '}
      <i>Można jej użyć tylko raz.</i>
      <br />
      <Box inline textColor="red">
        <b>Zestaw wędrowca zasłony</b>
      </Box>
      : dwa przedmioty. <b>Przesuwacz zasłony</b> do 4 razy teleportuje cię
      spory kawałek do przodu, a <b>pochodnia pustki</b> natychmiast przesyła
      przedmioty współwyznawcom.
    </Box>
  );
};

const StructureForge = (_props) => {
  return (
    <Box>
      <Image
        src={resolveAsset('cult-forge.gif')}
        width="48px"
        style={{
          imageRendering: 'pixelated',
          float: 'left',
        }}
      />
      W{' '}
      <Box inline textColor="red">
        kuźni
      </Box>{' '}
      wykuwa się nieświętą broń dla armii wielkiej{' '}
      <Box inline textColor="#aa1c1c">
        <b>Nar&apos;Sie</b>
      </Box>
      . Może wytworzyć 3 różne przedmioty:
      <br />
      <Box inline textColor="red">
        <b>Wzmocniona zbroja</b>
      </Box>
      : wzmocnione szaty, które całkowicie blokują ograniczoną liczbę ataków na
      noszącego.
      <br />
      <Box inline textColor="red">
        <b>Szaty biczownika</b>
      </Box>
      : szaty pobłogosławione krwawą szybkością. Pozwalają poruszać się z
      nieludzką prędkością, ale noszący otrzymuje większe obrażenia.
      <br />
      <Box inline textColor="red">
        <b>Lustrzana tarcza</b>
      </Box>
      : nieświęta tarcza, która przywołuje iluzje do twojej obrony. Można nią
      rzucić, by kogoś przewrócić.
    </Box>
  );
};

const StructurePylon = (_props) => {
  return (
    <Box>
      <Image
        src={resolveAsset('cult-pylon.gif')}
        width="48px"
        style={{
          imageRendering: 'pixelated',
          float: 'left',
        }}
      />
      <Box inline textColor="red">
        Pylon
      </Box>{' '}
      to unoszący się kryształ pobłogosławiony przez{' '}
      <Box inline textColor="#aa1c1c">
        <b>Nar&apos;Sie</b>
      </Box>
      . Powoli zamienia pobliskie podłogi w runiczne płyty i leczy pobliskich
      kultystów.
      <br />
      Runiczna podłoga jest odporna (choć nie całkowicie) na zmiany atmosfery, a
      runy kreśli się na niej szybciej.
    </Box>
  );
};

const StructureSection = (_props) => {
  const [tab, setTab] = useLocalState('structureTab', 1);
  return (
    <Section title="Budowle">
      <Tabs>
        <Tabs.Tab selected={tab === 1} onClick={() => setTab(1)}>
          Ołtarz
        </Tabs.Tab>
        <Tabs.Tab selected={tab === 2} onClick={() => setTab(2)}>
          Archiwum
        </Tabs.Tab>
        <Tabs.Tab selected={tab === 3} onClick={() => setTab(3)}>
          Kuźnia
        </Tabs.Tab>
        <Tabs.Tab selected={tab === 4} onClick={() => setTab(4)}>
          Pylon
        </Tabs.Tab>
      </Tabs>
      {tab === 1 && <StructureAltar />}
      {tab === 2 && <StructureArchives />}
      {tab === 3 && <StructureForge />}
      {tab === 4 && <StructurePylon />}
      <br />
      <i>
        Każdą budowlę kultu można odczepić od podłogi i z powrotem
        przytwierdzić, uderzając ją sztyletem rytualnym.
      </i>
    </Section>
  );
};

const BloodMagicSection = (_props) => {
  const [tab, setTab] = useLocalState('magicTab', 1);
  return (
    <Stack>
      <Stack.Item>
        <Tabs vertical>
          <Tabs.Tab selected={tab === 1} onClick={() => setTab(1)}>
            Przygotuj magię krwi
          </Tabs.Tab>
          <Tabs.Tab selected={tab === 2} onClick={() => setTab(2)}>
            Ogłuszenie
          </Tabs.Tab>
          <Tabs.Tab selected={tab === 3} onClick={() => setTab(3)}>
            Teleportacja
          </Tabs.Tab>
          <Tabs.Tab selected={tab === 4} onClick={() => setTab(4)}>
            Impuls elektromagnetyczny
          </Tabs.Tab>
          <Tabs.Tab selected={tab === 5} onClick={() => setTab(5)}>
            Cieniste kajdany
          </Tabs.Tab>
          <Tabs.Tab selected={tab === 6} onClick={() => setTab(6)}>
            Spaczona konstrukcja
          </Tabs.Tab>
          <Tabs.Tab selected={tab === 7} onClick={() => setTab(7)}>
            Przywołaj ekwipunek bojowy
          </Tabs.Tab>
          <Tabs.Tab selected={tab === 8} onClick={() => setTab(8)}>
            Przywołaj sztylet rytualny
          </Tabs.Tab>
          <Tabs.Tab selected={tab === 9} onClick={() => setTab(9)}>
            Halucynacje
          </Tabs.Tab>
          <Tabs.Tab selected={tab === 10} onClick={() => setTab(10)}>
            Ukryj obecność
          </Tabs.Tab>
          <Tabs.Tab selected={tab === 11} onClick={() => setTab(11)}>
            Rytuały krwi
          </Tabs.Tab>
        </Tabs>
      </Stack.Item>
      <Stack.Divider />
      <Stack.Item>
        {tab === 1 && (
          <Box>
            <Image
              src={resolveAsset('cult-carve.png')}
              width="32px"
              style={{
                imageRendering: 'pixelated',
                float: 'left',
              }}
            />
            <Box inline textColor="red">
              Przygotuj magię krwi
            </Box>{' '}
            pozwala wyciąć runy na własnym ciele, by potem rzucać magię krwi.
            Nie da się ich wykryć, dopóki nie zostaną użyte, i przydają się w
            wielu sytuacjach.
            <br />
            Zwykle możesz mieć wycięte tylko 1 zaklęcie naraz, ale na runie{' '}
            <b>Wzmocnienia</b> wytniesz ich aż 4!
            <br />
            <b>Uwaga</b>: większość magii krwi nie działa na osoby święte
            (kapelana) ani na kogoś z ochroną przed magią (np. trzymającego
            świętego arbuza).
          </Box>
        )}
        {tab === 2 && (
          <Box>
            <h2>
              <Box inline textColor="#FF0000">
                <i>Fuu ma&apos;jin!</i>
              </Box>
            </h2>
            <b>Nazwa</b>: Ogłuszenie
            <br />
            <b>Ładunki</b>: 1
            <br />
            <p>
              Potężne zaklęcie, które przy dotyku ogłusza i ucisza ofiarę.
              Proste, czyste i skuteczne w wielu sytuacjach.
            </p>
            <p>
              Paraliżuje na 16 sekund, ucisza na 12 sekund, a przez 30 sekund
              (od chwili ogłuszenia) ofiara bełkocze w mowie kultu. Na cyborga
              działa jak silny impuls elektromagnetyczny.
            </p>
            <p>
              <b>Nie działa na załogę z implantem ochrony umysłu!</b>
            </p>
            <p>
              Bełkocząca w mowie kultu ofiara mówi w niepokojący, niezrozumiały
              sposób. Gdy krzyczy tak przez radio, zwykle zdradza, że na
              pokładzie jest kult (chyba że barman rozdał o wiele za dużo
              Nar&apos;Sourów).
            </p>
          </Box>
        )}
        {tab === 3 && (
          <Box>
            <h2>
              <Box inline textColor="#551A8B">
                <i>Sas&apos;so c&apos;arta forbici!</i>
              </Box>
            </h2>
            <b>Nazwa</b>: Teleportacja
            <b>Ładunki</b>: 1
            <p>
              Natychmiast teleportuje ciebie, kogoś albo coś na nakreśloną runę
              teleportacji.
            </p>
          </Box>
        )}
        {tab === 4 && (
          <Box>
            <h2>
              <Box inline textColor="#4D94FF">
                <i>Ta&apos;gh fara&apos;qha fel d&apos;amar det!!</i>
              </Box>
            </h2>
            <b>Nazwa</b>: Impuls elektromagnetyczny
            <br />
            <b>Ładunki</b>: 1
            <p>
              Potężne zaklęcie, które przekuwa mroczną energię w impuls
              elektromagnetyczny. Cała elektronika w okolicy psuje się albo
              wyłącza.
            </p>
          </Box>
        )}
        {tab === 5 && (
          <Box>
            <h2>
              <Box inline textColor="#2a2a2a">
                <i>In&apos;otum Lig&apos;abis!</i>
              </Box>
            </h2>
            <b>Nazwa</b>: Cieniste kajdany
            <br />
            <b>Ładunki</b>: 4
            <p>
              Dyskretne zaklęcie, które zakłada ofierze cieniste kajdanki i
              ucisza ją na 10 sekund. Służy do pętania załogi do czasu
              nawrócenia. Kajdany znikają, gdy ofiara zostanie nawrócona.
            </p>
          </Box>
        )}
        {tab === 6 && (
          <Box>
            <h2>
              <Box inline textColor="#2a2a2a">
                <i>Ethra p&apos;ni dedol!</i>
              </Box>
            </h2>
            <b>Nazwa</b>: Spaczona konstrukcja
            <br />
            <b>Ładunki</b>: 1
            <p>
              Zamienia plastal w runiczny metal, 50 żelaza w powłokę konstruktu,
              żywe cyborgi i SI w konstrukty (po chwili), szkielety cyborgów w
              powłoki konstruktów, a śluzy w kruche runiczne śluzy (po chwili, w
              trybie walki).
            </p>
          </Box>
        )}
        {tab === 7 && (
          <Box>
            <b>Nazwa</b>: Przywołaj ekwipunek bojowy
            <b>Ładunki</b>: 1
            <p>
              Użyte na kultyście (także na sobie) przywołuje na niego nieziemską
              zbroję razem z mieczem kultu i bolasem.
            </p>
          </Box>
        )}
        {tab === 8 && (
          <Box>
            <h2>
              <Box inline textColor="red">
                <i>Wur d&apos;dai leev&apos;mai k&apos;sagan!!</i>
              </Box>
            </h2>
            <b>Nazwa</b>: Przywołaj sztylet rytualny
            <br />
            <b>Ładunki</b>: 1
            <p>
              Przywołuje sztylet rytualny do kreślenia run, jeśli zgubiłeś swój
              albo nie podniosłeś go z podłogi po nawróceniu. Aktywuj zaklęcie,
              a potem kliknij siebie.
            </p>
          </Box>
        )}
        {tab === 9 && (
          <Box>
            <b>Nazwa</b>: Halucynacje
            <br />
            <b>Ładunki</b>: 4
            <p>
              Po cichu przeklina czyjś umysł żywymi koszmarami, wywołując
              halucynacje. Działa z daleka i jest zupełnie bezgłośne.
            </p>
          </Box>
        )}
        {tab === 10 && (
          <Box>
            <h2>
              <Box inline textColor="red">
                <i>Kla&apos;atu barada nikt&apos;o!</i>
              </Box>
            </h2>
            <b>Nazwa</b>: Ukryj obecność
            <br />
            <b>Ładunki</b>: 10
            <p>
              Wielofunkcyjne zaklęcie, które na przemian ukrywa i odsłania
              pobliskie runy i budowle kultu w promieniu <b>5 pól</b>. Nadal
              możesz teleportować się na ukryte runy teleportacji i
              przygotowywać magię krwi na ukrytych runach wzmocnienia.
            </p>
            <p>
              Runiczne śluzy wyglądają wtedy jak zwykłe śluzy techniczne, ale
              przechodzić przez nie mogą tylko kultyści.
            </p>
          </Box>
        )}
        {tab === 11 && (
          <Box>
            <h2>
              <Box inline textColor="red">
                <i>Fel&apos;th Dol Ab&apos;orod!</i>
              </Box>
            </h2>
            <b>Nazwa</b>: Rytuały krwi
            <br />
            <b>Ładunki</b>: 5
            <p>
              Złożony rodzaj magii krwi. Leczy kultystów, przywołuje włócznię,
              wystrzeliwuje potężne krwawe pociski albo tworzy ogromny promień,
              który zamienia ściany i podłogi w budowle Nar&apos;Sie.
            </p>
            <p>
              Rytuały krwi zasila krew: dotknij dłonią podłogi (albo żywej
              ofiary), by wchłonąć krew potrzebną do rytuałów.
            </p>
          </Box>
        )}
      </Stack.Item>
    </Stack>
  );
};

const RunesSection = (_props) => {
  const [tab, setTab] = useLocalState('runeTab', 1);
  return (
    <Stack>
      <Stack.Item>
        <Tabs vertical>
          <Tabs.Tab selected={tab === 1} onClick={() => setTab(1)}>
            Ofiara
          </Tabs.Tab>
          <Tabs.Tab selected={tab === 2} onClick={() => setTab(2)}>
            Wzmocnienie
          </Tabs.Tab>
          <Tabs.Tab selected={tab === 3} onClick={() => setTab(3)}>
            Teleportacja
          </Tabs.Tab>
          <Tabs.Tab selected={tab === 4} onClick={() => setTab(4)}>
            Wskrzeszenie
          </Tabs.Tab>
          <Tabs.Tab selected={tab === 5} onClick={() => setTab(5)}>
            Bariera
          </Tabs.Tab>
          <Tabs.Tab selected={tab === 6} onClick={() => setTab(6)}>
            Przywołanie kultysty
          </Tabs.Tab>
          <Tabs.Tab selected={tab === 7} onClick={() => setTab(7)}>
            Wrząca krew
          </Tabs.Tab>
          <Tabs.Tab selected={tab === 8} onClick={() => setTab(8)}>
            Kraina duchów
          </Tabs.Tab>
          <Tabs.Tab selected={tab === 9} onClick={() => setTab(9)}>
            Apokalipsa
          </Tabs.Tab>
          <Tabs.Tab selected={tab === 10} onClick={() => setTab(10)}>
            Nar&apos;Sie
          </Tabs.Tab>
        </Tabs>
      </Stack.Item>
      <Stack.Divider />
      <Stack.Item>
        {tab === 1 && (
          <Box>
            <h2>
              <Box inline textColor="#FFFFFF">
                <i>Mah&apos;weyh pleggh at e&apos;ntrath!</i>
              </Box>
            </h2>
            <b>Nazwa</b>: runa Ofiary
            <br />
            <b>Wymagani kultyści</b>: 1 (ofiara z martwego, który nie jest
            celem), 2 (nawrócenie), 3 (ofiara z celu albo z żywej osoby)
            <p>
              Natychmiast nawraca na kult zwykłego członka załogi, który na niej
              leży, lecząc 75% jego obrażeń fizycznych i od poparzeń, i
              przywołuje sztylet rytualny.
            </p>
            <p>
              Załogi z implantem ochrony umysłu nie da się nawrócić, można ją
              tylko złożyć w ofierze (a konstrukty są nie mniej groźne niż
              ludzie).{' '}
              <b>
                Dlatego dobijaj ofiary z ochrony szybko, zanim ich radio albo
                czujniki kombinezonu cię zdradzą!
              </b>
            </p>
            <p>
              Ofiara zostaje rozerwana na strzępy, a jej dusza trafia do
              kamienia duszy, który można potem umieścić w powłoce konstruktu
              albo golema.
            </p>
          </Box>
        )}
        {tab === 2 && (
          <Box>
            <h2>
              <Box inline textColor="#0000FF">
                <i>H&apos;drak v&apos;loso, mir&apos;kanas verbot!</i>
              </Box>
            </h2>
            <b>Nazwa</b>: runa Wzmocnienia
            <br />
            <b>Wymagani kultyści</b>: 1
            <p>
              Pozwala kultystom przygotować więcej magii krwi dużo mniejszym
              kosztem. Na runie wzmocnienia limit zaklęć wynosi 4 zamiast 1.
            </p>
            <p>
              Do tego przygotowanie magii krwi trwa znacznie krócej i tracisz
              przy tym mniej krwi.
            </p>
          </Box>
        )}
        {tab === 3 && (
          <Box>
            <h2>
              <Box inline textColor="#551A8B">
                <i>Sas&apos;so c&apos;arta forbici!</i>
              </Box>
            </h2>
            <b>Nazwa</b>: runa Teleportacji
            <br />
            <b>Wymagani kultyści</b>: 1
            <p>
              Po użyciu przenosi wszystko, co na niej stoi, na inną runę
              teleportacji. Przy kreśleniu runy teleportacji nadajesz jej nazwę.
            </p>
            <p>
              <b>Uwaga:</b>{' '}
              <i>
                Teleportacja z Lavalandu albo z kosmosu sprawi, że runa docelowa
                jasno rozbłyśnie i otworzy szczelinę w rzeczywistości, która
                może zdradzić nie tylko runę, ale i położenie waszej głównej
                bazy. Wybieraj miejsca run rozważnie!
              </i>
            </p>
          </Box>
        )}
        {tab === 4 && (
          <Box>
            <h2>
              <Box inline textColor="#C80000">
                <i>
                  Pasnar val&apos;keriam usinar. Savrae ines amutan.
                  Yam&apos;toth remium il&apos;tarat!
                </i>
              </Box>
            </h2>
            <b>Nazwa</b>: runa Wskrzeszenia
            <br />
            <b>Wymagani kultyści</b>: 1
            <p>
              Każda ofiara złożona na runie Ofiary dodaje tej runie jeden
              (wspólny) ładunek. Połóż zwłoki kultysty na runie i aktywuj ją, a
              wróci do życia, co kosztuje aż trzy ładunki. Na start dostajecie
              jedno darmowe wskrzeszenie, więc używajcie go oszczędnie.
            </p>
            <p>
              Kultystę w katatonii (rozłączonego albo w trybie ducha) można
              obudzić z nową duszą, kładąc go na runie Wskrzeszenia i aktywując
              ją. Takie wskrzeszenie nie zużywa ładunków.
            </p>
          </Box>
        )}
        {tab === 5 && (
          <Box>
            <h2>
              <Box inline textColor="#7D1717">
                <i>Khari&apos;d! Eske&apos;te tannin!</i>
              </Box>
            </h2>
            <b>Nazwa</b>: runa Bariery
            <br />
            <b>Wymagani kultyści</b>: 1
            <p>
              Po aktywacji tworzy na 5 minut niewidzialną ścianę blokującą
              przejście. Ponowna aktywacja to odwraca.
            </p>
            <p>
              Aktywacja jednej runy bariery uruchamia łańcuchowo inne runy
              bariery leżące do 2 pól od siebie. Odwrócenie runy bariery nie
              wyłącza łańcuchowo pozostałych.
            </p>
            <p>
              Aktywacja i dezaktywacja kosztuje 2 obrażenia fizyczne
              (niezależnie od liczby run w łańcuchu). Aktywne runy bariery lekko
              falują i zwykle są jaśniejsze.
            </p>
          </Box>
        )}
        {tab === 6 && (
          <Box>
            <h2>
              <Box inline textColor="#00FF00">
                <i>N&apos;ath reth sh&apos;yro eth d&apos;rekkathnor!</i>
              </Box>
            </h2>
            <b>Nazwa</b>: runa Przywołania kultysty
            <br />
            <b>Wymagani kultyści</b>: 2
            <p>
              Natychmiast przywołuje na runę dowolnego żywego kultystę, po czym
              runa znika.
            </p>
            <p>
              <b>Działa tylko na głównej stacji</b>, ale może ściągnąć kultystów
              niemal skądkolwiek!
            </p>
            <p>
              Nie działa na skrępowanych kultystów, którzy są przypięci albo
              ciągnięci.
            </p>
          </Box>
        )}
        {tab === 7 && (
          <Box>
            <h2>
              <Box inline textColor="#CC5500">
                <i>Dedo ol&apos;btoh!</i>
              </Box>
            </h2>
            <b>Nazwa</b>: runa Wrzącej krwi
            <br />
            <b>Wymagani kultyści</b>: 3
            <p>
              Po aktywacji wysysa trochę zdrowia z przywołujących i wysyła trzy
              raniące impulsy w każdego, kto widzi runę, zadając 25/50/75
              obrażeń, po równo fizycznych i od poparzeń. Gdy efekt się skończy,
              runa na chwilę podpala wszystko, co na niej stoi.
            </p>
            <p>
              Niektóre rasy, np. golemy, nie mają krwi, więc ta runa na nie nie
              działa. Kultystom Ratvara zadaje dodatkowe obrażenia
              wytrzymałości.
            </p>
          </Box>
        )}
        {tab === 8 && (
          <Box>
            <h2>
              <Box inline textColor="#7D1717">
                <i>Gal&apos;h&apos;rfikk harfrandid mud&apos;gib!</i>
              </Box>
            </h2>
            <b>Nazwa</b>: runa Krainy duchów
            <br />
            <b>Wymagani kultyści</b>: 1
            <p>Ta runa daje ci dwie potężne możliwości:</p>
            <p>
              <b>1)</b> Materializację duchów jako półprzezroczystych
              homunkulusów, czyli słabych, humanoidalnych kultystów bez
              instynktu samozachowawczego. Żeby je podtrzymać, musisz zostać na
              runie, a każdy przywołany homunkulus z czasem zadaje ci obrażenia
              fizyczne. Jeśli po przywołaniu ducha utkniesz na runie, zetrzyj ją
              sztyletem rytualnym, zanim za bardzo oberwiesz.
              <br />
              Ta możliwość działa tylko na samej stacji, bo w kosmosie i na
              Lavalandzie zasłona nie jest dość słaba, by dać duchom fizyczną
              postać.
            </p>
            <p>
              <b>2)</b> Wzniesienie się jako mroczny duch. Ta możliwość nie
              kosztuje zdrowia i daje ci niemal nieograniczoną wiedzę! W tej
              postaci możesz korzystać z informacji od duchów, porozumiewać się
              z kultem swoim grzmiącym głosem, a nawet oznaczyć cel, który
              reszta kultu będzie &quot;namierzać&quot;. Możesz to zrobić także
              po zmaterializowaniu duchów, by prowadzić je w walce:
              zmaterializowane duchy widzą zwykłe duchy, więc widzą też ciebie,
              gdy prowadzisz je do boju!
            </p>
          </Box>
        )}
        {tab === 9 && (
          <Box>
            <h2>
              <Box inline textColor="#7D1717">
                <i>Ta&apos;gh fara&apos;qha fel d&apos;amar det!</i>
              </Box>
            </h2>
            <b>Nazwa</b>: runa Apokalipsy
            <br />
            <b>Wymagani kultyści</b>: 3
            <p>
              Zwiastun czasów ostatecznych. Jej siła zależy od tego, jak silna
              jest załoga w porównaniu z kultem. Wywołuje m.in. potężny impuls
              elektromagnetyczny, wyjątkowe halucynacje u niekultystów, a jeśli
              kultowi idzie źle, także pewne wydarzenia. Można ją nakreślić
              tylko w miejscach rytuału Nar&apos;Sie i odbiera to miejsce na
              przyszłe przywołanie Nar&apos;Sie.
            </p>
            <p>
              Tak jak Rytuał Rozdarcia Wymiarów, runę Apokalipsy można nakreślić
              tylko w jednym z 3 miejsc rytuału. Po nakreśleniu runy Apokalipsy
              w danym miejscu nie da się już przywołać tam Nar&apos;Sie.
            </p>
          </Box>
        )}
        {tab === 10 && (
          <Box>
            <h2>
              <Box inline textColor="#7D1717">
                <i>TOK-LYR RQA-NAP G&apos;OLT-ULOFT!!</i>
              </Box>
            </h2>
            <b>Nazwa</b>: runa Nar&apos;Sie
            <br />
            <b>Wymagani kultyści</b>: 9
            <p>
              Ta runa rozdziera bariery między wymiarami, przywołując Geometrę.
              Potrzebuje wolnego miejsca 3x3 i można ją nakreślić tylko w 3
              miejscach na stacji. Wskazany cel musi zostać wcześniej złożony w
              ofierze. Rozpoczęcie kreślenia tworzy wokół kreślącego słabe pole
              siłowe i zdradza całej stacji jego położenie. Kreślącego trzeba
              bronić przez 45 sekund, aż runa będzie gotowa.
            </p>
            <p>
              Gdy runa jest gotowa, musi na niej stanąć 9 kultystów, konstruktów
              lub przywołanych duchów. Wtedy można ją aktywować i sprowadzić
              samą Nar&apos;Sie.
            </p>
          </Box>
        )}
      </Stack.Item>
    </Stack>
  );
};

const PowersSection = (_props) => {
  const [tab, setTab] = useLocalState('powersTab', 1);
  return (
    <Section title="Moce">
      <Stack vertical>
        <Stack.Item>
          <Stack>
            <Stack.Item>
              <Image
                src={resolveAsset('dagger.png')}
                width="32px"
                style={{
                  imageRendering: 'pixelated',
                  float: 'left',
                }}
              />
              Twój{' '}
              <Box inline textColor="red">
                sztylet rytualny
              </Box>{' '}
              to podstawowe narzędzie kultu Nar&apos;Sie!
              <br />
              Pozwala szybko kreślić na podłodze{' '}
              <Box inline textColor="red">
                krwawe runy
              </Box>{' '}
              o najróżniejszych mocach!
            </Stack.Item>
            <Stack.Divider />
            <Stack.Item>
              <Image
                src={resolveAsset('cult-comms.png')}
                width="32px"
                style={{
                  imageRendering: 'pixelated',
                  float: 'left',
                }}
              />
              Używaj{' '}
              <Box inline textColor="red">
                Komunii
              </Box>
              , by porozumiewać się z innymi kultystami. Tak przekazane
              wiadomości słyszą wszyscy kultyści.
              <br />
              Uważaj jednak, bo osoby stojące blisko ciebie też cię usłyszą!
            </Stack.Item>
          </Stack>
        </Stack.Item>
        <Stack.Divider />
        <Stack.Item>
          <Tabs>
            <Tabs.Tab selected={tab === 1} onClick={() => setTab(1)}>
              Magia krwi
            </Tabs.Tab>
            <Tabs.Tab selected={tab === 2} onClick={() => setTab(2)}>
              Runy
            </Tabs.Tab>
          </Tabs>
          {tab === 1 && <BloodMagicSection />}
          {tab === 2 && <RunesSection />}
        </Stack.Item>
      </Stack>
    </Section>
  );
};

export const AntagInfoBloodCult = (_props) => {
  const { data } = useBackend<Info>();
  const { objectives } = data;
  return (
    <Window width={750} height={900} theme="narsie">
      <Window.Content scrollable>
        <Stack vertical fill>
          <Stack.Item>
            <AntagInfoHeader name="Kultysta krwi" asset="bloodcult.png" />
          </Stack.Item>
          <Stack.Item>
            <RitualsSection />
          </Stack.Item>
          <Stack.Item>
            <PowersSection />
          </Stack.Item>
          <Stack.Item>
            <StructureSection />
          </Stack.Item>
          <Stack.Item grow>
            <ObjectivesSection objectives={objectives} />
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};
