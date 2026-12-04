import { ru } from "./ru";
import { en } from "./en";
import type { Locale } from "../config";

export type { MessageKey, Messages } from "./ru";

export const messages: Record<Locale, Record<string, string>> = { ru, en };
