import type { BooleanLike } from 'tgui-core/react';

export enum ShuttleState {
  BUYING_SHUTTLE = 'buying_shuttle',
  CHANGING_STATUS = 'changing_status',
  MAIN = 'main',
  MESSAGES = 'messages',
  // NSV13 - cele misji
  OBJECTIVES = 'objectives',
}

// AQUILA: jukebox, który kapitan może puścić przez nagłośnienie statku
export type PAJukebox = {
  ref: string;
  name: string;
  area: string;
  playing: BooleanLike;
  title: string | null;
  shipwide: BooleanLike;
};

export type Shuttle = {
  name: string;
  description: string;
  creditCost: number;
  illegal: BooleanLike;
  prerequisites: string | null;
  ref: string;
};

export type Message = {
  // Klucz wybranej odpowiedzi (possible_answers to lista asocjacyjna w DM)
  answered: string | 0;
  content: string;
  title: string;
  possibleAnswers: Record<string, string>;
};

// NSV13 - cele misji
export type Objective = {
  brief: string;
  status: number;
};

export type CommsConsoleData = {
  alertLevel: string;
  alertLevelTick: number;
  authenticated: BooleanLike;
  authorizeName: string;
  budget: number;
  canBuyShuttles: string | 0 | 1;
  canLogOut: BooleanLike;
  canMakeAnnouncement: BooleanLike;
  canMessageAssociates: BooleanLike;
  canPrintAIControlCode: BooleanLike;
  canRecallShuttles: BooleanLike;
  canRequestNuke: BooleanLike;
  // AQUILA: ERT i wybudzanie załogi z kriostazy
  canRequestERT: BooleanLike;
  reinforcementActionReady: BooleanLike;
  crewWakeActionReady: BooleanLike;
  canSendToSectors: BooleanLike;
  canSetAlertLevel: string | BooleanLike;
  canToggleEmergencyAccess: BooleanLike;
  // AQUILA: kapitan wyłącza oświetlenie nocne
  canToggleNightShift: BooleanLike;
  nightShiftDisabled: BooleanLike;
  // AQUILA: nagłośnienie statku (jukebox na cały statek)
  canControlPA?: BooleanLike;
  paOnShip?: BooleanLike;
  paJukeboxes?: PAJukebox[];
  emagged: BooleanLike;
  emergencyAccess: BooleanLike;
  hasConnection: BooleanLike;
  importantActionReady: BooleanLike;
  lineOne: string;
  lineTwo: string;
  messages: Message[];
  page: ShuttleState;
  shuttles: Shuttle[];
  shuttleCalled: BooleanLike;
  shuttleCalledPreviously: BooleanLike;
  shuttleCanEvacOrFailReason: string | 1;
  shuttleLastCalled: string | BooleanLike;
  shuttleRecallable: BooleanLike;
  // NSV13 - cele misji
  announced_objectives: BooleanLike;
  mission_briefing: string;
  notoriety: string;
  objectives: Record<string, Objective>;
  // AQUILA - wybór misji przez kapitana
  mission_choices?: MissionChoice[];
  mission_choice_extension?: BooleanLike;
  can_choose_mission?: BooleanLike;
  // AQUILA - najemnicy: reputacja u frakcji
  reputation?: Reputation[];
  fame?: number;
  fame_rank?: string;
  fame_win?: number;

  // static_data
  callShuttleReasonMinLength: number;
  maxMessageLength: number;
  maxStatusLineLength: number;
};

export type MissionChoice = {
  id: string;
  name: string;
  brief: string;
  client_name?: string;
  contract?: string;
  reputation?: string;
};

export type Reputation = {
  id: string;
  name: string;
  value: number;
  tier: string;
  tier_index: number;
};
