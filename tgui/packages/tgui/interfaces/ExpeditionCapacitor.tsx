// AQUILA - wyprawa: bateria kondensatorów (aquila/code/modules/overmap/expedition/expedition_puzzle_types.dm)
import {
  Button,
  LabeledList,
  NoticeBox,
  ProgressBar,
  Section,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Data = {
  solved: boolean;
  charge: number;
  stable_time: number;
  hold_time: number;
  low: number;
  high: number;
  in_band: number;
  banks: number;
};

export const ExpeditionCapacitor = (props) => {
  const { act, data } = useBackend<Data>();
  return (
    <Window width={360} height={230}>
      <Window.Content>
        {!!data.solved && (
          <NoticeBox success>Zabezpieczenie zwolnione.</NoticeBox>
        )}
        <Section
          title="Bateria kondensatorów"
          buttons={
            <Button
              icon="bolt"
              disabled={!!data.solved}
              onClick={() => act('discharge')}
            >
              Rozładuj
            </Button>
          }
        >
          <LabeledList>
            <LabeledList.Item label="Ładunek">
              <ProgressBar
                value={data.charge}
                minValue={0}
                maxValue={100}
                ranges={{
                  good: [data.low, data.high],
                  average: [0, data.low],
                  bad: [data.high, 100],
                }}
              >
                {data.charge}%
              </ProgressBar>
            </LabeledList.Item>
            <LabeledList.Item label="Stabilnie">
              <ProgressBar
                value={data.stable_time}
                minValue={0}
                maxValue={data.hold_time}
              >
                {data.stable_time} / {data.hold_time} s
              </ProgressBar>
            </LabeledList.Item>
            <LabeledList.Item label="Baterie w pasie">
              {data.in_band} / {data.banks}
            </LabeledList.Item>
          </LabeledList>
        </Section>
      </Window.Content>
    </Window>
  );
};
