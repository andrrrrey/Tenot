import rawTemplates = require('./filter-templates.generated.json');
import { applyCategoryExtensions } from './filter-templates.extra';

export type FilterTemplateField = {
  key: string;
  label: string;
  type: 'TEXT' | 'NUMBER' | 'BOOLEAN' | 'SELECT' | 'MULTISELECT';
  unit: string | null;
  options: string[] | null;
  required: boolean;
  filterable: boolean;
  showInForm: boolean;
  sortOrder: number;
};

export type FilterTemplateNode = {
  name: string;
  templateKey: string;
  fields: FilterTemplateField[];
  children: FilterTemplateNode[];
};

export type FilterTemplate = {
  profile: string;
  name: string;
  source: string;
  root: FilterTemplateNode;
};

// Сгенерированное дерево + ручные дополнения (новые разделы, подкатегории, переносы)
export const FILTER_TEMPLATES = applyCategoryExtensions(rawTemplates as FilterTemplate[]);

export const FILTER_PROFILES = [
  { value: 'NONE', label: 'Без дополнительных параметров' },
  { value: 'AUTO', label: 'Авто' },
  ...FILTER_TEMPLATES.map(({ profile, name }) => ({ value: profile, label: name })),
];
