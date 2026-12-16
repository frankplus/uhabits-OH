// A small ZIP writer for the CSV export. The original writes the archive with java.util.zip.ZipOutputStream;
// the platform's zlib.compressFile names its entries after the directory it is handed, so the archive is built
// here entry by entry (stored, no compression) to keep the original's flat entry names: Habits.csv,
// Scores.csv, Checkmarks.csv and one "NNN Habit/Checkmarks.csv" per selected habit.
import { fileIo } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'ZipWriter';
const SIG_LOCAL = 0x04034b50;
const SIG_CENTRAL = 0x02014b50;
const SIG_END = 0x06054b50;
const METHOD_STORE = 0;
const VERSION = 20;

/** One member of the archive: the name as it appears inside the zip and its bytes. */
export interface ZipEntry {
  name: string;
  data: Uint8Array;
}

/** The CRC-32 of the entry's bytes, as the zip header carries it. */
function crc32(data: Uint8Array): number {
  let crc = 0xFFFFFFFF;
  for (let i = 0; i < data.length; i++) {
    crc = crc ^ data[i];
    for (let bit = 0; bit < 8; bit++) {
      crc = (crc >>> 1) ^ (0xEDB88320 & -(crc & 1));
    }
  }
  return (crc ^ 0xFFFFFFFF) >>> 0;
}

/** A growable little-endian byte buffer for the zip's headers. */
class Bytes {
  private parts: Uint8Array[] = [];
  private total: number = 0;

  u16(value: number): void {
    const b = new Uint8Array(2);
    b[0] = value & 0xFF;
    b[1] = (value >>> 8) & 0xFF;
    this.push(b);
  }

  u32(value: number): void {
    const b = new Uint8Array(4);
    b[0] = value & 0xFF;
    b[1] = (value >>> 8) & 0xFF;
    b[2] = (value >>> 16) & 0xFF;
    b[3] = (value >>> 24) & 0xFF;
    this.push(b);
  }

  raw(part: Uint8Array): void {
    this.push(part);
  }

  text(value: string): void {
    const encoded = new util.TextEncoder().encodeInto(value);
    const exact = new Uint8Array(encoded.length);
    exact.set(encoded);
    this.push(exact);
  }

  private push(part: Uint8Array): void {
    this.parts.push(part);
    this.total += part.length;
  }

  size(): number {
    return this.total;
  }

  toArrayBuffer(): ArrayBuffer {
    const out = new Uint8Array(this.total);
    let offset = 0;
    for (let i = 0; i < this.parts.length; i++) {
      out.set(this.parts[i], offset);
      offset += this.parts[i].length;
    }
    return out.buffer;
  }
}

export class ZipWriter {
  /** Write the archive at `path` with the given entries, in order. */
  static write(path: string, entries: ZipEntry[]): void {
    try {
      const file = fileIo.openSync(path,
        fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      try {
        const now = new Date();
        const dosTime = ((now.getHours() << 11) | (now.getMinutes() << 5) | Math.floor(now.getSeconds() / 2)) & 0xFFFF;
        const dosDate = (((now.getFullYear() - 1980) << 9) | ((now.getMonth() + 1) << 5) | now.getDate()) & 0xFFFF;
        const central = new Bytes();
        let offset = 0;
        for (let i = 0; i < entries.length; i++) {
          const entry = entries[i];
          const name = new util.TextEncoder().encodeInto(entry.name);
          const nameBytes = new Uint8Array(name.length);
          nameBytes.set(name);
          const crc = crc32(entry.data);
          const size = entry.data.length;

          const local = new Bytes();
          local.u32(SIG_LOCAL);
          local.u16(VERSION);
          local.u16(0);
          local.u16(METHOD_STORE);
          local.u16(dosTime);
          local.u16(dosDate);
          local.u32(crc);
          local.u32(size);
          local.u32(size);
          local.u16(nameBytes.length);
          local.u16(0);
          local.raw(nameBytes);
          local.raw(entry.data);
          fileIo.writeSync(file.fd, local.toArrayBuffer());

          central.u32(SIG_CENTRAL);
          central.u16(VERSION);
          central.u16(VERSION);
          central.u16(0);
          central.u16(METHOD_STORE);
          central.u16(dosTime);
          central.u16(dosDate);
          central.u32(crc);
          central.u32(size);
          central.u32(size);
          central.u16(nameBytes.length);
          central.u16(0);
          central.u16(0);
          central.u16(0);
          central.u16(0);
          central.u32(0);
          central.u32(offset);
          central.raw(nameBytes);

          offset += local.size();
        }
        const centralSize = central.size();
        fileIo.writeSync(file.fd, central.toArrayBuffer());

        const end = new Bytes();
        end.u32(SIG_END);
        end.u16(0);
        end.u16(0);
        end.u16(entries.length);
        end.u16(entries.length);
        end.u32(centralSize);
        end.u32(offset);
        end.u16(0);
        fileIo.writeSync(file.fd, end.toArrayBuffer());
      } finally {
        fileIo.closeSync(file);
      }
    } catch (err) {
      hilog.error(0x0001, TAG, 'writing the archive failed: %{public}s', JSON.stringify(err));
      throw err as Error;
    }
  }
}
