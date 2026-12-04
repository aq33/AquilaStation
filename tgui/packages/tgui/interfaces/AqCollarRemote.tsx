// AQUILA - obroże więzienne (aquila/code/modules/clothing/neck/prisoner_collar.dm).
// Lista obroży wspólna dla pilota i sekcji „Obroże” w konsoli zarządzania więźniami.
import {
  Box,
  Button,
  LabeledList,
  NoticeBox,
  Section,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type PrisonerCollar = {
  ref: string;
  name: string;
  kind: 'antimagic' | 'shock' | 'explosive';
  wearer: string | null;
  location: string;
  locked: BooleanLike;
  shock_ready: BooleanLike;
  detonating: BooleanLike;
};

type CollarData = {
  collars?: PrisonerCollar[];
  can_detonate?: BooleanLike;
};

const CollarDisplay = (props: {
  collar: PrisonerCollar;
  canDetonate: BooleanLike;
}) => {
  const { act } = useBackend<CollarData>();
  const { collar, canDetonate } = props;

  return (
    <LabeledList>
      <LabeledList.Item label="Obroża">{collar.name}</LabeledList.Item>
      <LabeledList.Item label="Nosiciel">
        {collar.wearer || <Box color="label">nikt jej nie nosi</Box>}
      </LabeledList.Item>
      <LabeledList.Item label="Położenie">{collar.location}</LabeledList.Item>
      <LabeledList.Item label="Opcje">
        <Button
          icon={collar.locked ? 'lock' : 'lock-open'}
          disabled={!collar.wearer}
          onClick={() => act('collar_lock', { ref: collar.ref })}
        >
          {collar.locked ? 'Odblokuj' : 'Zablokuj'}
        </Button>
        {collar.kind === 'shock' && (
          <Button
            icon="bolt"
            color="average"
            disabled={!collar.wearer || !collar.shock_ready}
            onClick={() => act('collar_shock', { ref: collar.ref })}
          >
            Poraź
          </Button>
        )}
        {collar.kind === 'explosive' && (
          <Button
            icon="bomb"
            color="bad"
            disabled={
              !canDetonate ||
              !collar.wearer ||
              !collar.locked ||
              !!collar.detonating
            }
            tooltip={canDetonate ? undefined : 'Wymaga dostępu do zbrojowni'}
            onClick={() => act('collar_detonate', { ref: collar.ref })}
          >
            {collar.detonating ? 'Odliczanie...' : 'Detonuj'}
          </Button>
        )}
      </LabeledList.Item>
      <LabeledList.Divider />
    </LabeledList>
  );
};

export const CollarList = () => {
  const { data } = useBackend<CollarData>();
  const { collars = [], can_detonate } = data;

  if (collars.length === 0) {
    return <NoticeBox>Nie wykryto obroży.</NoticeBox>;
  }
  return (
    <>
      {collars.map((collar) => (
        <CollarDisplay
          key={collar.ref}
          collar={collar}
          canDetonate={can_detonate}
        />
      ))}
    </>
  );
};

export const AqCollarRemote = () => {
  return (
    <Window width={400} height={450} title="Pilot obroży więziennych">
      <Window.Content>
        <Section title="Sparowane obroże" fill scrollable>
          <CollarList />
        </Section>
      </Window.Content>
    </Window>
  );
};
