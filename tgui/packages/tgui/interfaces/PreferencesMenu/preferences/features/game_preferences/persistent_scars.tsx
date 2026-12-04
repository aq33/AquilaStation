import { CheckboxInput, FeatureToggle } from '../base';

export const persistent_scars: FeatureToggle = {
  name: 'Trwałe blizny postaci',
  category: 'GAMEPLAY',
  description:
    'Zachowuje blizny po ciężkich ranach z przeżytych zmian dla tego samego slotu postaci. Śmierć lub zmiana ciała czyści blizny.',
  component: CheckboxInput,
};
