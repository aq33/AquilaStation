import {
  Box,
  Button,
  LabeledList,
  NoticeBox,
  Section,
  Stack,
  Table,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type AntibodyEntry = {
  id: string;
  name: string;
  danger: string;
  sold: boolean;
  sold_value: number;
};

type AntibodyAnalyserData = {
  has_beaker: boolean;
  beaker_name?: string;
  last_status: string;
  antibodies: AntibodyEntry[];
  sold_total: number;
};

export const AntibodyAnalyser = () => {
  const { act, data } = useBackend<AntibodyAnalyserData>();
  const antibodies = data.antibodies || [];

  return (
    <Window width={580} height={460} title="Analizator Przeciwciał ExoNet">
      <Window.Content scrollable>
        <Stack vertical>
          <Stack.Item>
            <Section
              title="Załadowana próbka"
              buttons={
                <Button
                  icon="eject"
                  disabled={!data.has_beaker}
                  onClick={() => act('eject')}
                >
                  Wysuń pojemnik
                </Button>
              }
            >
              <LabeledList>
                <LabeledList.Item label="Pojemnik">
                  {data.has_beaker ? (
                    <b>{data.beaker_name}</b>
                  ) : (
                    <Box color="label">Brak załadowanej próbki</Box>
                  )}
                </LabeledList.Item>
                <LabeledList.Item label="Eksporty ExoNet (runda)">
                  {data.sold_total || 0} szt. (podział 70% Cargo / 30% Medbay)
                </LabeledList.Item>
              </LabeledList>
            </Section>
          </Stack.Item>

          <Stack.Item>
            <NoticeBox info>{data.last_status}</NoticeBox>
          </Stack.Item>

          <Stack.Item>
            <Section title="Wykryte przeciwciała">
              {!data.has_beaker ? (
                <Box color="label">
                  Włóż zlewkę z krwią ozdrowieńca, próbkę pobraną przez
                  ekstraktor lub fiolkę ze szczepionką.
                </Box>
              ) : antibodies.length === 0 ? (
                <Box color="label">
                  W załadowanym pojemniku nie znaleziono rozpoznawalnych
                  przeciwciał.
                </Box>
              ) : (
                <Table>
                  <Table.Row header>
                    <Table.Cell>Szczep / Przeciwciało</Table.Cell>
                    <Table.Cell>Zagrożenie</Table.Cell>
                    <Table.Cell>ExoNet</Table.Cell>
                    <Table.Cell textAlign="right">Akcje</Table.Cell>
                  </Table.Row>
                  {antibodies.map((entry) => (
                    <Table.Row key={entry.id}>
                      <Table.Cell>
                        <b>{entry.name}</b>
                      </Table.Cell>
                      <Table.Cell>{entry.danger}</Table.Cell>
                      <Table.Cell>
                        {entry.sold ? (
                          <Box color="good">
                            Sprzedano ({entry.sold_value} kr.)
                          </Box>
                        ) : (
                          <Box color="average">Nowe na ExoNet</Box>
                        )}
                      </Table.Cell>
                      <Table.Cell textAlign="right">
                        <Button
                          icon="satellite-dish"
                          disabled={entry.sold}
                          onClick={() =>
                            act('export_exonet', { id: entry.id })
                          }
                        >
                          Sprzedaj ExoNet
                        </Button>
                        <Button
                          icon="prescription-bottle"
                          onClick={() =>
                            act('print_vaccine', { id: entry.id })
                          }
                        >
                          Drukuj szczepionkę
                        </Button>
                      </Table.Cell>
                    </Table.Row>
                  ))}
                </Table>
              )}
            </Section>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};
