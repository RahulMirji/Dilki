import { execFile } from "node:child_process";
import { promisify } from "node:util";
import { mkdtemp, writeFile, readFile, stat, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { UnsafeImage } from "../../uploads/infrastructure/media-scanner.js";
import { verificationPolicy } from "../domain/verification-policy.js";

const execute = promisify(execFile);
const allocationLimit = String(64 * 1024 * 1024);
const probeOptions = [
  "-max_alloc",
  allocationLimit,
  "-protocol_whitelist",
  "file",
  "-format_whitelist",
  "mov",
  "-probesize",
  "15000000",
  "-analyzeduration",
  "2000000",
  "-max_probe_packets",
  "1000",
  "-max_streams",
  "2",
  "-threads",
  "2",
];

interface VideoStream {
  codec_type?: string;
  codec_name?: string;
  width?: number;
  height?: number;
  coded_width?: number;
  coded_height?: number;
  duration?: string;
  start_time?: string;
  avg_frame_rate?: string;
  r_frame_rate?: string;
  sample_aspect_ratio?: string;
  nb_frames?: string;
  channels?: number;
  sample_rate?: string;
  disposition?: { attached_pic?: number };
  side_data_list?: { rotation?: number }[];
}
interface VideoProbe {
  streams?: VideoStream[];
  format?: { duration?: string; format_name?: string; start_time?: string };
}

async function mediaCommand(
  program: "ffprobe" | "ffmpeg",
  args: string[],
  timeout: number,
) {
  // All shell text is fixed. Filenames and command flags remain positional argv.
  // Linux also enforces a 1 GiB address-space / 60 CPU-second / 2 MiB file cap.
  const linux = process.platform === "linux";
  try {
    return await execute(
      linux ? "/bin/sh" : program,
      linux
        ? [
            "-c",
            'set -e; ulimit -v 1048576; ulimit -t 60; ulimit -f 4096; ulimit -n 64; exec "$@"',
            "verification-media",
            program,
            ...args,
          ]
        : args,
      {
        timeout,
        killSignal: "SIGKILL",
        maxBuffer: 256 * 1024,
        encoding: "utf8",
        env: {
          ...process.env,
          AV_LOG_FORCE_NOCOLOR: "1",
          OMP_NUM_THREADS: "2",
          OPENBLAS_NUM_THREADS: "2",
          // glibc's per-thread arenas reserve virtual memory even when RSS is
          // small. Bound them so Ubuntu x86-64 codecs fit the address-space cap.
          MALLOC_ARENA_MAX: "2",
        },
      },
    );
  } catch (error) {
    const failure = error as NodeJS.ErrnoException & {
      killed?: boolean;
      stderr?: string;
    };
    // Missing binaries/encoders, allocator exhaustion and timed-out workers are
    // infrastructure failures; keep their source quarantined for the job's
    // existing bounded retry policy.
    if (
      failure.code === "ENOENT" ||
      failure.code === "ENOMEM" ||
      failure.killed ||
      Number(failure.code) === 127 ||
      Number(failure.code) === 125 ||
      /Unknown encoder|Encoder .* not found|malloc of size \d+ failed|cannot allocate memory|out of memory/i.test(
        failure.stderr ?? "",
      )
    )
      throw error;
    const rejected = new UnsafeImage("VIDEO_FORMAT_INVALID");
    rejected.cause = error;
    throw rejected;
  }
}

function checkBytes(bytes: Buffer, maximum: number) {
  if (bytes.length > maximum) throw new UnsafeImage("UPLOAD_SIZE_INVALID");
  if (bytes.length < 12 || bytes.toString("ascii", 4, 8) !== "ftyp")
    throw new UnsafeImage("VIDEO_FORMAT_INVALID");
}

async function probe(file: string): Promise<VideoProbe> {
  const { stdout } = await mediaCommand(
    "ffprobe",
    [
      "-v",
      "error",
      ...probeOptions,
      "-show_entries",
      "stream=codec_type,codec_name,width,height,coded_width,coded_height,duration,start_time,avg_frame_rate,r_frame_rate,sample_aspect_ratio,nb_frames,channels,sample_rate:stream_disposition=attached_pic:stream_side_data=rotation:format=duration,format_name,start_time",
      "-of",
      "json",
      file,
    ],
    20_000,
  );
  try {
    const result: unknown = JSON.parse(stdout);
    if (!result || typeof result !== "object") throw new Error("Invalid probe");
    return result as VideoProbe;
  } catch {
    throw new UnsafeImage("VIDEO_FORMAT_INVALID");
  }
}

function frameRate(value?: string) {
  if (!value || !/^\d+\/\d+$/.test(value)) return NaN;
  const [numerator, denominator] = value.split("/").map(Number);
  return numerator / denominator;
}

function inspect(data: VideoProbe, source: boolean) {
  const streams = Array.isArray(data.streams) ? data.streams : [];
  const videos = streams.filter((s) => s?.codec_type === "video");
  const audios = streams.filter((s) => s?.codec_type === "audio");
  const video = videos[0],
    audio = audios[0];
  if (
    streams.length !== 2 ||
    videos.length !== 1 ||
    audios.length !== 1 ||
    video.codec_name !== "h264" ||
    !(source ? ["aac", "amr_nb"] : ["aac"]).includes(audio.codec_name ?? "") ||
    video.disposition?.attached_pic ||
    !data.format?.format_name?.split(",").includes("mp4")
  )
    throw new UnsafeImage("VIDEO_FORMAT_INVALID");

  for (const duration of [
    data.format.duration,
    video.duration,
    audio.duration,
  ]) {
    const seconds = Number(duration);
    if (!Number.isFinite(seconds) || seconds < 14 || seconds > 16.5)
      throw new UnsafeImage("VIDEO_DURATION_INVALID");
  }
  for (const start of [
    data.format.start_time,
    video.start_time,
    audio.start_time,
  ]) {
    if (
      start !== undefined &&
      (!Number.isFinite(Number(start)) ||
        Number(start) < 0 ||
        Number(start) > 1)
    )
      throw new UnsafeImage("VIDEO_DURATION_INVALID");
  }

  const width = video.width,
    height = video.height;
  const fps = frameRate(video.avg_frame_rate);
  const nominalFps = frameRate(video.r_frame_rate);
  if (
    !Number.isInteger(width) ||
    !Number.isInteger(height) ||
    !width ||
    !height ||
    Math.min(width, height) < 720 ||
    Math.max(width, height) > 1920 ||
    (video.coded_width !== undefined &&
      (video.coded_width < width || video.coded_width > 1920)) ||
    (video.coded_height !== undefined &&
      (video.coded_height < height || video.coded_height > 1920)) ||
    !Number.isFinite(fps) ||
    // Camera frames can arrive below 15 fps. Normalize their timing before
    // enforcing the stricter published-file frame-rate requirement.
    fps < (source ? 5 : 15) ||
    fps > 60 ||
    (!source &&
      (!Number.isFinite(nominalFps) || nominalFps < 15 || nominalFps > 60)) ||
    (video.nb_frames !== undefined &&
      (!Number.isInteger(Number(video.nb_frames)) ||
        Number(video.nb_frames) < 1 ||
        Number(video.nb_frames) > 1000)) ||
    (video.sample_aspect_ratio !== undefined &&
      video.sample_aspect_ratio !== "1:1" &&
      video.sample_aspect_ratio !== "N/A")
  )
    throw new UnsafeImage("VIDEO_DIMENSIONS_INVALID");

  const audioRate = Number(audio.sample_rate);
  if (
    !Number.isInteger(audio.channels) ||
    !audio.channels ||
    audio.channels > 2 ||
    !Number.isFinite(audioRate) ||
    audioRate < 8000 ||
    audioRate > 48000
  )
    throw new UnsafeImage("VIDEO_FORMAT_INVALID");
  for (const sideData of video.side_data_list ?? []) {
    if (
      sideData.rotation !== undefined &&
      (!Number.isFinite(sideData.rotation) || sideData.rotation % 90 !== 0)
    )
      throw new UnsafeImage("VIDEO_DIMENSIONS_INVALID");
  }
  return { width, height };
}

/** Strict validator for the final, normalized H264/AAC MP4 only. */
export async function validateVerificationVideo(bytes: Buffer) {
  checkBytes(bytes, verificationPolicy.maxOutputBytes);
  const directory = await mkdtemp(join(tmpdir(), "dilki-verification-"));
  try {
    const file = join(directory, "recording.mp4");
    await writeFile(file, bytes, { mode: 0o600 });
    return inspect(await probe(file), false);
  } finally {
    await rm(directory, { recursive: true, force: true });
  }
}

/** Sanitize only the allowed camera formats, then validate the generated file. */
export async function normalizeVerificationVideo(input: Buffer) {
  checkBytes(input, verificationPolicy.maxBytes);
  const directory = await mkdtemp(join(tmpdir(), "dilki-verification-"));
  try {
    const source = join(directory, "source.mp4"),
      output = join(directory, "normalized.mp4");
    await writeFile(source, input, { mode: 0o600 });
    const sourceProbe = await probe(source);
    inspect(sourceProbe, true);
    await mediaCommand(
      "ffmpeg",
      [
        "-hide_banner",
        "-loglevel",
        "error",
        "-nostdin",
        "-y",
        "-xerror",
        "-filter_threads",
        "1",
        "-filter_complex_threads",
        "1",
        ...probeOptions,
        "-err_detect",
        "explode",
        // Autorotation is enabled by default. Its explicit boolean syntax
        // differs between the Ubuntu and Homebrew FFmpeg versions.
        "-i",
        source,
        "-map",
        "0:v:0",
        "-map",
        "0:a:0",
        "-sn",
        "-dn",
        "-map_metadata",
        "-1",
        "-map_metadata:s:v",
        "-1",
        "-map_metadata:s:a",
        "-1",
        "-map_chapters",
        "-1",
        // Autorotation runs before these filters; the encoded pixels therefore
        // preserve the camera's orientation after every source tag is discarded.
        "-vf",
        "scale=w='if(gte(iw,ih),trunc(720*iw/ih/2)*2,720)':h='if(gte(iw,ih),720,trunc(720*ih/iw/2)*2)',setsar=1,fps=30,setpts=PTS-STARTPTS",
        "-af",
        "aresample=48000,asetpts=PTS-STARTPTS",
        "-c:v",
        "libx264",
        "-preset",
        "fast",
        "-pix_fmt",
        "yuv420p",
        "-threads:v",
        "2",
        "-b:v",
        "800000",
        "-maxrate:v",
        "800000",
        "-bufsize:v",
        "800000",
        "-g",
        "60",
        "-a53cc",
        "0",
        "-bsf:v",
        "filter_units=remove_types=6",
        "-c:a",
        "aac",
        "-threads:a",
        "1",
        "-b:a",
        "64000",
        "-ac",
        "1",
        "-ar",
        "48000",
        "-flags:v",
        "+bitexact",
        "-flags:a",
        "+bitexact",
        "-fflags",
        "+bitexact",
        "-metadata",
        "encoder=",
        "-metadata:s:v:0",
        "encoder=",
        "-metadata:s:a:0",
        "encoder=",
        "-metadata:s:v:0",
        "rotate=",
        "-metadata:s:v:0",
        "handler_name=Video",
        "-metadata:s:a:0",
        "handler_name=Audio",
        "-max_muxing_queue_size",
        "128",
        "-muxing_queue_data_threshold",
        "1048576",
        "-t",
        "16.5",
        "-fs",
        String(verificationPolicy.maxOutputBytes),
        "-movflags",
        "+faststart",
        "-f",
        "mp4",
        output,
      ],
      60_000,
    );
    const size = (await stat(output)).size;
    if (size > verificationPolicy.maxOutputBytes)
      throw new UnsafeImage("UPLOAD_SIZE_INVALID");
    const bytes = await readFile(output);
    checkBytes(bytes, verificationPolicy.maxOutputBytes);
    const normalizedProbe = await probe(output);
    const dimensions = inspect(normalizedProbe, false);
    // Reject an encoder that satisfies the cap by truncating speech or video.
    if (
      Math.abs(
        Number(normalizedProbe.format?.duration) -
          Number(sourceProbe.format?.duration),
      ) > 0.3
    )
      throw new UnsafeImage("VIDEO_DURATION_INVALID");
    return { bytes, ...dimensions };
  } finally {
    // execFile resolves/rejects only after the child has exited, including SIGKILL
    // on deadlines, so no native process can keep writing after cleanup.
    await rm(directory, { recursive: true, force: true });
  }
}
