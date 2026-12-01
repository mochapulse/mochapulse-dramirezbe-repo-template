/**
 * Filesystem paths for Node programs. Everything the program writes lives under `~/.<package>`.
 *
 * Resolve every path here and nowhere else. Nothing is created at import time: call
 * `ensureDirs()` once at startup. Not for browser code.
 */

import { mkdirSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";

export const PROGRAM = "<package>";
// Use `.${PROGRAM}-config` when the program also keeps a project-local ".<package>/" folder.
const HOME_NAME = `.${PROGRAM}`;

/** The program home directory, `~/.<package>`. */
export const home = (): string => join(homedir(), HOME_NAME);
/** Directory for databases. */
export const dbDir = (): string => join(home(), "db");
/** Directory for caches. */
export const cacheDir = (): string => join(home(), "cache");
/** Directory for log files. */
export const logDir = (): string => join(home(), "logs");

/** Create the program home and its subdirectories without touching existing content. */
export function ensureDirs(): string {
  for (const dir of [home(), dbDir(), cacheDir(), logDir()]) {
    mkdirSync(dir, { recursive: true });
  }
  return home();
}
