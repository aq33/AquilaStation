import {
  Button,
  Icon,
  Input,
  LabeledList,
  Section,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Data = {
  occupied: BooleanLike;
  open: BooleanLike;
  interrogating: BooleanLike;
  occupant: {
    name?: string;
    stat?: number;
  };
  trigger: string;
};

export const HypnoChair = (props) => {
  const { act, data } = useBackend<Data>();
  const { occupant = {} } = data;
  return (
    <Window width={375} height={480}>
      <Window.Content>
        <Section title="Informacje" backgroundColor="#450F44">
          Komora wzmocnionych przesłuchań wpaja przesłuchiwanemu głęboko
          zakorzeniony wyzwalacz transu. Po zakończeniu zabiegu wypowiedzenie
          wszczepionej frazy zapewnia władzom natychmiastowe i całkowite
          posłuszeństwo oraz prawdomówność.
        </Section>
        <Section title="Przesłuchiwany" textAlign="center">
          <LabeledList>
            <LabeledList.Item label="Imię">
              {occupant.name || 'Brak przesłuchiwanego'}
            </LabeledList.Item>
            {!!data.occupied && (
              <LabeledList.Item
                label="Stan"
                color={
                  occupant.stat === 0
                    ? 'good'
                    : occupant.stat === 3
                      ? 'bad'
                      : 'average'
                }
              >
                {occupant.stat === 0
                  ? 'Przytomny'
                  : occupant.stat === 3
                    ? 'Martwy'
                    : 'Nieprzytomny'}
              </LabeledList.Item>
            )}
          </LabeledList>
        </Section>
        <Section title="Obsługa" textAlign="center">
          <LabeledList>
            <LabeledList.Item label="Drzwi">
              <Button
                icon={data.open ? 'unlock' : 'lock'}
                color={data.open ? 'default' : 'red'}
                onClick={() => act('door')}
              >
                {data.open ? 'Otwarte' : 'Zamknięte'}
              </Button>
            </LabeledList.Item>
            <LabeledList.Item label="Fraza-wyzwalacz">
              <Input
                value={data.trigger}
                onBlur={(value) =>
                  act('set_phrase', {
                    phrase: value,
                  })
                }
              />
            </LabeledList.Item>
            <LabeledList.Item label="Przesłuchanie">
              <Button icon="code-branch" onClick={() => act('interrogate')}>
                {data.interrogating
                  ? 'Przerwij przesłuchanie'
                  : 'Rozpocznij wzmocnione przesłuchanie'}
              </Button>
              {!!data.interrogating && <Icon name="cog" color="orange" spin />}
            </LabeledList.Item>
          </LabeledList>
        </Section>
      </Window.Content>
    </Window>
  );
};
