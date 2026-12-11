import Image from "next/image";
import gem from "../../../mobile/assets/art/diamond-gem.webp";
import pair from "../../../mobile/assets/art/diamond-pair.webp";
import trio from "../../../mobile/assets/art/diamond-trio.webp";
import crystals from "../../../mobile/assets/art/diamond-crystals.webp";
import popular from "../../../mobile/assets/art/diamond-crystals-popular.webp";
import chest from "../../../mobile/assets/art/diamond-chest.webp";
import small from "../../../mobile/assets/art/diamond-chest-small.webp";
import medium from "../../../mobile/assets/art/diamond-chest-medium.webp";
import large from "../../../mobile/assets/art/diamond-chest-large.webp";
import balance from "../../../mobile/assets/art/diamond-balance-crystals.webp";

const artwork = [
  gem,
  pair,
  trio,
  crystals,
  popular,
  chest,
  small,
  medium,
  large,
];
export function WalletArt({
  index = 0,
  className = "",
}: {
  index?: number;
  className?: string;
}) {
  return (
    <Image
      src={artwork[Math.min(Math.max(index, 0), artwork.length - 1)]}
      className={`wallet-art ${className}`}
      alt=""
      unoptimized
    />
  );
}
export function WalletBalanceArt() {
  return (
    <Image src={balance} className="wallet-balance-art" alt="" unoptimized />
  );
}
