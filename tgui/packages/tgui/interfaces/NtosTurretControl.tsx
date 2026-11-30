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
  arc: number;
  targets: Targets;
  log: string[];
  ammo?: number;
  ammo_max?: number;
  feeder?: number | null;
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
            disabled={disabled}
            onClick={() => act('mode', { ref: turret.ref })}
          >
            {turret.lethal ? 'Zabijanie' : 'Ogłuszanie'}
          </Button>
        </>
      }
    >
      <LabeledList>
        <LabeledList.Item label="Stan">{statusText(turret)}</LabeledList.Item>
        <LabeledList.Item label="Łuk ostrzału">
          {turret.arc >= 360 ? 'Dookoła' : `${turret.arc}°`}
        </LabeledList.Item>
        {turret.ammo_max !== undefined && (
          <LabeledList.Item label="Magazyn">
            {turret.ammo_max ? `${turret.ammo}/${turret.ammo_max}` : 'Brak'}
          </LabeledList.Item>
        )}
        {turret.ammo_max !== undefined && (
          <LabeledList.Item label="Podajnik">
            {turret.feeder === null || turret.feeder === undefined
              ? 'Brak'
              : `${turret.feeder}`}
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
