import Image from "next/image";
import Link from "next/link";
import mark from "../assets/dilki-brand-mark.webp";

export function Brand({ footer = false }: { footer?: boolean }) {
  return <Link href="/" className={`brand${footer ? " brand-footer" : ""}`} aria-label="Dilki home">
    <Image src={mark} alt="" width={52} height={44} className="brand-mark" priority={!footer} />
    <span>Dilki</span>
  </Link>;
}
