// AQUILA EDIT - sterowanie wieżyczkami (aquila/code/modules/modular_computers/file_system/programs/turret_control.dm)
import {
  Box,
  Button,
  Collapsible,
  LabeledList,
  NoticeBox,
  Section,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { NtosWindow } from '../layouts';

type Targets = Record<string, boolean>;

type Turret = {
  ref: string;
  name: string;
  area: string;
  on: boolean;
  lethal: boolean;
  broken: boolean;
  unpowered: boolean;
  anchored: boolean;
  locked_out: boolean;
  targets: Targets;
  log: string[];
  st580?: boolean;
  radial?: boolean;
  knocked_down?: boolean;
  ammo?: number;
  ammo_max?: number;
};

type Data = {
  turrets: Turret[];
};

const TARGET_LABELS: [string, string][] = [
  ['check_records', 'Sprawdzaj kartotekę'],
  ['criminals', 'Poszukiwani'],
  ['auth_weapons', 'Broń bez pozwolenia'],
  ['stun_all', 'Wszyscy bez dostępu'],
  ['check_anomalies', 'Obce formy życia'],
  ['shoot_unloyal', 'Bez implantu lojalności'],
  ['target_cyborgs', 'Cyborgi'],
];

const statusText = (turret: Turret) => {
  if (turret.broken) {
    return 'Zniszczona';
  }
  if (turret.knocked_down) {
    return 'Przewrócona';
  }
  if (!turret.anchored) {
    return 'Odkręcona';
  }
  if (turret.unpowered) {
    return 'Bez zasilania';
  }
  if (turret.locked_out) {
    return 'Nie odpowiada';
  }
  return turret.on ? 'Włączona' : 'Wyłączona';
};

const TurretEntry = (props: { turret: Turret }) => {
  const { act } = useBackend<Data>();
  const { turret } = props;
  const disabled = turret.broken || turret.locked_out;
  return (
    <Section
      title={turret.name}
      buttons={
        <>
          <Button
            icon="power-off"
            selected={turret.on}
            disabled={disabled}
            onClick={() => act('power', { ref: turret.ref })}
          >
            {turret.on ? 'Wyłącz' : 'Włącz'}
          </Button>
          <Button
            icon={turret.lethal ? 'skull' : 'bolt'}
            color={turret.lethal ? 'bad' : 'average'}
            disabled={disabled || turret.st580}
            tooltip={turret.st580 ? 'ST-580 strzela tylko ostrą amunicją' : ''}
            onClick={() => act('mode', { ref: turret.ref })}
          >
            {turret.lethal ? 'Zabijanie' : 'Ogłuszanie'}
          </Button>
        </>
      }
    >
      <LabeledList>
        <LabeledList.Item label="Stan">{statusText(turret)}</LabeledList.Item>
        {!!turret.st580 && (
          <LabeledList.Item
            label="Tryb ostrzału"
            buttons={
              <Button
                icon={turret.radial ? 'circle-notch' : 'chevron-up'}
                disabled={disabled}
                onClick={() => act('radial', { ref: turret.ref })}
              >
                Przełącz
              </Button>
            }
          >
            {turret.radial ? 'Dookoła (zasięg 5)' : 'Sektor przed sobą (zasięg 7)'}
          </LabeledList.Item>
        )}
        {!!turret.st580 && (
          <LabeledList.Item label="Bęben">
            {`${turret.ammo}/${turret.ammo_max}`}
          </LabeledList.Item>
        )}
      </LabeledList>
      <Collapsible title="Kogo atakować">
        {TARGET_LABELS.map(([flag, label]) => (
          <Button.Checkbox
            key={flag}
            checked={!!turret.targets[flag]}
            disabled={disabled}
            onClick={() => act('target', { ref: turret.ref, flag })}
          >
            {label}
          </Button.Checkbox>
        ))}
      </Collapsible>
      <Collapsible title={`Dziennik strzałów (${turret.log.length})`}>
        {turret.log.length === 0 ? (
          <Box color="label">Brak wpisów.</Box>
        ) : (
          <>
            {turret.log
              .slice()
              .reverse()
              .map((line, i) => (
                <Box key={i}>{line}</Box>
              ))}
            <Button
              icon="trash"
              mt={1}
              onClick={() => act('clear_log', { ref: turret.ref })}
            >
              Wyczyść dziennik
            </Button>
          </>
        )}
      </Collapsible>
    </Section>
  );
};

export const NtosTurretControl = (_) => {
  const { data } = useBackend<Data>();
  const { turrets = [] } = data;
  const areas: Record<string, Turret[]> = {};
  for (const turret of turrets) {
    if (!areas[turret.area]) {
      areas[turret.area] = [];
    }
    areas[turret.area].push(turret);
  }
  const areaNames = Object.keys(areas).sort();
  return (
    <NtosWindow width={520} height={600}>
      <NtosWindow.Content scrollable>
        {turrets.length === 0 ? (
          <NoticeBox info>Na tym okręcie nie ma wieżyczek.</NoticeBox>
        ) : (
          areaNames.map((area) => (
            <Collapsible key={area} title={area} open>
              {areas[area].map((turret) => (
                <TurretEntry key={turret.ref} turret={turret} />
              ))}
            </Collapsible>
          ))
        )}
      </NtosWindow.Content>
    </NtosWindow>
  );
};
